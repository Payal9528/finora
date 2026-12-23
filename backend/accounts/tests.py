
from typing import cast

from django.contrib.auth import get_user_model
from django.test import TestCase
from django.utils import timezone

from rest_framework.test import APIClient

from accounts.models import Account, AccountAdjustment
from accounts.serializers import AccountSerializer
from transactions.models import Transaction, Transfer
from audit.models import AuditLog


User = get_user_model()


class AccountBalanceTests(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            username="finora_balance_test",
            email="finora_balance_test@example.com",
            password="TestPassword123!"
        )

        self.bank = Account.objects.create(
            user=self.user,
            name="Test Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000
        )

        self.cash = Account.objects.create(
            user=self.user,
            name="Test Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=50000
        )

    def get_balance(self, account):
        serializer = AccountSerializer(account)
        data = cast(dict[str, object], serializer.data)
        return cast(int, data["current_balance_paise"])

    def test_opening_balance(self):
        self.assertEqual(self.get_balance(self.bank), 100000)

    def test_income_increases_balance(self):
        Transaction.objects.create(
            user=self.user,
            account=self.bank,
            transaction_type="income",
            amount_paise=20000,
            title="Test Income",
            transaction_date=timezone.now()
        )

        self.assertEqual(self.get_balance(self.bank), 120000)

    def test_expense_decreases_balance(self):
        Transaction.objects.create(
            user=self.user,
            account=self.bank,
            transaction_type="expense",
            amount_paise=30000,
            title="Test Expense",
            transaction_date=timezone.now()
        )

        self.assertEqual(self.get_balance(self.bank), 70000)

    def test_incoming_transfer_increases_balance(self):
        Transfer.objects.create(
            user=self.user,
            from_account=self.bank,
            to_account=self.cash,
            amount_paise=20000,
            transfer_date=timezone.now()
        )

        self.assertEqual(self.get_balance(self.cash), 70000)

    def test_outgoing_transfer_decreases_balance(self):
        Transfer.objects.create(
            user=self.user,
            from_account=self.bank,
            to_account=self.cash,
            amount_paise=20000,
            transfer_date=timezone.now()
        )

        self.assertEqual(self.get_balance(self.bank), 80000)

    def test_deleting_transfer_restores_balances(self):
        transfer = Transfer.objects.create(
            user=self.user,
            from_account=self.bank,
            to_account=self.cash,
            amount_paise=20000,
            transfer_date=timezone.now()
        )

        self.assertEqual(self.get_balance(self.bank), 80000)
        self.assertEqual(self.get_balance(self.cash), 70000)

        transfer.delete()

        self.assertEqual(self.get_balance(self.bank), 100000)
        self.assertEqual(self.get_balance(self.cash), 50000)


class AccountAPISecurityTests(TestCase):

    def setUp(self):
        self.client: APIClient = APIClient()

        self.user1 = User.objects.create_user(
            username="finora_security_user1",
            email="finora_security_user1@example.com",
            password="TestPassword123!"
        )

        self.user2 = User.objects.create_user(
            username="finora_security_user2",
            email="finora_security_user2@example.com",
            password="TestPassword123!"
        )

        self.account1 = Account.objects.create(
            user=self.user1,
            name="User 1 Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000
        )

        self.account2 = Account.objects.create(
            user=self.user2,
            name="User 2 Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=200000
        )

        self.accounts_url = "/api/accounts/"

    def test_unauthenticated_user_cannot_view_accounts(self):
        response = self.client.get(self.accounts_url)
        self.assertEqual(response.status_code, 401)

    def test_unauthenticated_user_cannot_create_account(self):
        response = self.client.post(
            self.accounts_url,
            {
                "name": "Unauthorized Account",
                "account_type": "cash",
                "currency_code": "INR",
                "opening_balance_paise": 10000
            },
            format="json"
        )

        self.assertEqual(response.status_code, 401)

    def test_user_can_only_see_own_accounts(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.get(self.accounts_url)

        self.assertEqual(response.status_code, 200)

        data = response.data

        if isinstance(data, dict):
            data = data["results"]

        account_ids = [item["id"] for item in data]

        self.assertIn(self.account1.id, account_ids)
        self.assertNotIn(self.account2.id, account_ids)

    def test_user_cannot_view_other_users_account(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.get(
            f"{self.accounts_url}{self.account2.id}/"
        )

        self.assertEqual(response.status_code, 404)

    def test_user_cannot_update_other_users_account(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.patch(
            f"{self.accounts_url}{self.account2.id}/",
            {"name": "Hacked Account"},
            format="json"
        )

        self.assertEqual(response.status_code, 404)

        self.account2.refresh_from_db()
        self.assertEqual(self.account2.name, "User 2 Bank")

    def test_user_cannot_delete_other_users_account(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.delete(
            f"{self.accounts_url}{self.account2.id}/"
        )

        self.assertEqual(response.status_code, 404)

        self.assertTrue(
            Account.objects.filter(id=self.account2.id).exists()
        )


class AccountAdjustmentAPITests(TestCase):

    def setUp(self):
        self.client: APIClient = APIClient()

        self.user = User.objects.create_user(
            username="finora_adjustment_test",
            email="finora_adjustment_test@example.com",
            password="TestPassword123!"
        )

        self.other_user = User.objects.create_user(
            username="finora_adjustment_other",
            email="finora_adjustment_other@example.com",
            password="TestPassword123!"
        )

        self.account = Account.objects.create(
            user=self.user,
            name="Adjustment Test Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=100000
        )

        self.other_account = Account.objects.create(
            user=self.other_user,
            name="Other User Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=50000
        )

        self.adjustment_url = (
            f"/api/accounts/{self.account.id}/adjustments/"
        )

        self.client.force_authenticate(user=self.user)

    def get_balance(self):
        self.account.refresh_from_db()
        serializer = AccountSerializer(self.account)
        data = cast(dict[str, object], serializer.data)
        return cast(int, data["current_balance_paise"])

    def test_positive_adjustment_increases_balance(self):
        response = self.client.post(
            self.adjustment_url,
            {
                "amount_paise": 50000,
                "reason": "Cash balance correction"
            },
            format="json"
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(self.get_balance(), 150000)

        self.assertEqual(
            AccountAdjustment.objects.filter(
                account=self.account
            ).count(),
            1
        )

    def test_negative_adjustment_decreases_balance(self):
        response = self.client.post(
            self.adjustment_url,
            {
                "amount_paise": -20000,
                "reason": "Cash balance correction"
            },
            format="json"
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(self.get_balance(), 80000)

    def test_insufficient_balance_adjustment_is_rejected(self):
        response = self.client.post(
            self.adjustment_url,
            {
                "amount_paise": -200000,
                "reason": "Insufficient balance test"
            },
            format="json"
        )

        self.assertEqual(response.status_code, 400)
        self.assertEqual(self.get_balance(), 100000)

        self.assertEqual(
            AccountAdjustment.objects.filter(
                account=self.account
            ).count(),
            0
        )

    def test_zero_adjustment_is_rejected(self):
        response = self.client.post(
            self.adjustment_url,
            {
                "amount_paise": 0,
                "reason": "Zero adjustment test"
            },
            format="json"
        )

        self.assertEqual(response.status_code, 400)

        self.assertEqual(
            AccountAdjustment.objects.filter(
                account=self.account
            ).count(),
            0
        )

    def test_adjustment_history_returns_saved_records(self):
        AccountAdjustment.objects.create(
            account=self.account,
            amount_paise=50000,
            reason="First adjustment",
            adjustment_date=timezone.now()
        )

        AccountAdjustment.objects.create(
            account=self.account,
            amount_paise=-20000,
            reason="Second adjustment",
            adjustment_date=timezone.now()
        )

        response = self.client.get(self.adjustment_url)

        self.assertEqual(response.status_code, 200)
        self.assertEqual(len(response.data), 2)

        amounts = [
            item["amount_paise"]
            for item in response.data
        ]

        self.assertCountEqual(amounts, [50000, -20000])

    def test_rejected_adjustment_is_not_saved(self):
        response = self.client.post(
            self.adjustment_url,
            {
                "amount_paise": -200000,
                "reason": "Rejected adjustment"
            },
            format="json"
        )

        self.assertEqual(response.status_code, 400)

        self.assertFalse(
            AccountAdjustment.objects.filter(
                account=self.account,
                reason="Rejected adjustment"
            ).exists()
        )

    def test_adjustment_collection_does_not_allow_patch(self):
        response = self.client.patch(
            self.adjustment_url,
            {"reason": "Changed reason"},
            format="json"
        )

        self.assertEqual(response.status_code, 405)

    def test_adjustment_collection_does_not_allow_delete(self):
        response = self.client.delete(self.adjustment_url)

        self.assertEqual(response.status_code, 405)

    def test_user_cannot_view_other_users_adjustment_history(self):
        other_url = (
            f"/api/accounts/{self.other_account.id}/adjustments/"
        )

        response = self.client.get(other_url)

        self.assertEqual(response.status_code, 404)

    def test_user_cannot_adjust_other_users_account(self):
        other_url = (
            f"/api/accounts/{self.other_account.id}/adjustments/"
        )

        response = self.client.post(
            other_url,
            {
                "amount_paise": 10000,
                "reason": "Unauthorized adjustment"
            },
            format="json"
        )

        self.assertEqual(response.status_code, 400)

        self.assertFalse(
            AccountAdjustment.objects.filter(
                account=self.other_account
            ).exists()
        )

class AccountAuditIntegrationTests(TestCase):

    def setUp(self):
        self.client = APIClient()

        self.user = User.objects.create_user(
            username="finora_account_audit",
            email="finora_account_audit@example.com",
            password="TestPassword123!",
        )

        self.client.force_authenticate(user=self.user)

        self.accounts_url = "/api/accounts/"

        self.account = Account.objects.create(
            user=self.user,
            name="Audit Test Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000,
        )

    def test_account_creation_creates_audit_log(self):
        response = self.client.post(
            self.accounts_url,
            {
                "name": "New Audit Account",
                "account_type": "cash",
                "currency_code": "INR",
                "opening_balance_paise": 50000,
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)

        log = AuditLog.objects.get(
            user=self.user,
            action="create",
            model_name="accounts.Account",
            object_id=str(response.data["id"]),
        )

        self.assertEqual(
            log.after_data["name"],
            "New Audit Account",
        )

    def test_account_update_creates_before_and_after_snapshots(self):
        response = self.client.patch(
            f"{self.accounts_url}{self.account.id}/",
            {"name": "Updated Audit Bank"},
            format="json",
        )

        self.assertEqual(response.status_code, 200)

        log = AuditLog.objects.get(
            user=self.user,
            action="update",
            model_name="accounts.Account",
            object_id=str(self.account.id),
        )

        self.assertEqual(
            log.before_data["name"],
            "Audit Test Bank",
        )

        self.assertEqual(
            log.after_data["name"],
            "Updated Audit Bank",
        )

    def test_account_archive_and_restore_create_audit_logs(self):
        archive_response = self.client.post(
            f"{self.accounts_url}{self.account.id}/archive/",
        )

        self.assertEqual(archive_response.status_code, 200)

        restore_response = self.client.post(
            f"{self.accounts_url}{self.account.id}/restore/",
        )

        self.assertEqual(restore_response.status_code, 200)

        logs = AuditLog.objects.filter(
            user=self.user,
            action="update",
            model_name="accounts.Account",
            object_id=str(self.account.id),
        ).order_by("id")

        self.assertEqual(logs.count(), 2)

        archive_log = logs[0]
        restore_log = logs[1]

        self.assertTrue(archive_log.before_data["is_active"])
        self.assertFalse(archive_log.after_data["is_active"])

        self.assertFalse(restore_log.before_data["is_active"])
        self.assertTrue(restore_log.after_data["is_active"])

    def test_balance_adjustment_creates_audit_log(self):
        response = self.client.post(
            f"{self.accounts_url}{self.account.id}/adjustments/",
            {
                "amount_paise": 20000,
                "reason": "Audit balance correction",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)

        adjustment = AccountAdjustment.objects.get(
            account=self.account,
            reason="Audit balance correction",
        )

        log = AuditLog.objects.get(
            user=self.user,
            action="create",
            model_name="accounts.AccountAdjustment",
            object_id=str(adjustment.id),
        )

        self.assertEqual(
            log.after_data["amount_paise"],
            20000,
        )

        self.assertEqual(
            log.reason,
            "Audit balance correction",
        )

    def test_account_permanent_delete_is_rejected(self):
        response = self.client.delete(
            f"{self.accounts_url}{self.account.id}/",
        )

        self.assertEqual(response.status_code, 405)

        self.assertTrue(
            Account.objects.filter(
                id=self.account.id,
            ).exists()
        )
