
from django.contrib.auth import get_user_model
from django.test import TestCase
from django.utils import timezone

from rest_framework.test import APIClient
from audit.models import AuditLog

from accounts.models import Account
from transactions.models import Transaction, Transfer
from transactions.services import get_account_balance_paise


User = get_user_model()


class TransferAPITests(TestCase):

    def setUp(self):
        self.client = APIClient()

        self.user1 = User.objects.create_user(
            username="finora_test_user1",
            email="finora_test_user1@example.com",
            password="TestPassword123!",
        )

        self.user2 = User.objects.create_user(
            username="finora_test_user2",
            email="finora_test_user2@example.com",
            password="TestPassword123!",
        )

        self.bank = Account.objects.create(
            user=self.user1,
            name="Test Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        self.cash = Account.objects.create(
            user=self.user1,
            name="Test Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=0,
        )

        self.other_user_account = Account.objects.create(
            user=self.user2,
            name="Other User Account",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=50000,
        )

        self.client.force_authenticate(user=self.user1)

        self.transfer_url = "/api/transactions/transfers/"

    def create_transfer(self, amount=20000):
        return self.client.post(
            self.transfer_url,
            {
                "from_account": self.bank.id,
                "to_account": self.cash.pk,
                "amount_paise": amount,
                "transfer_date": timezone.now().isoformat(),
                "note": "Automated test transfer",
            },
            format="json",
        )

    def test_successful_transfer(self):
        response = self.create_transfer(20000)

        self.assertEqual(response.status_code, 201)

        self.assertEqual(
            Transfer.objects.filter(user=self.user1).count(),
            1,
        )

        self.assertEqual(
            get_account_balance_paise(self.bank),
            80000,
        )

        self.assertEqual(
            get_account_balance_paise(self.cash),
            20000,
        )

    def test_insufficient_balance_rejected(self):
        response = self.create_transfer(200000)

        self.assertEqual(response.status_code, 400)

        self.assertEqual(
            Transfer.objects.filter(user=self.user1).count(),
            0,
        )

    def test_same_account_transfer_rejected(self):
        response = self.client.post(
            self.transfer_url,
            {
                "from_account": self.bank.id,
                "to_account": self.bank.id,
                "amount_paise": 10000,
                "transfer_date": timezone.now().isoformat(),
            },
            format="json",
        )

        self.assertEqual(response.status_code, 400)

    def test_other_users_account_rejected(self):
        response = self.client.post(
            self.transfer_url,
            {
                "from_account": self.bank.id,
                "to_account": self.other_user_account.id,
                "amount_paise": 10000,
                "transfer_date": timezone.now().isoformat(),
            },
            format="json",
        )

        self.assertEqual(response.status_code, 400)

    def test_different_currency_transfer_rejected(self):
        usd_account = Account.objects.create(
            user=self.user1,
            name="Test USD Account",
            account_type="cash",
            currency_code="USD",
            opening_balance_paise=100000,
        )

        response = self.client.post(
            self.transfer_url,
            {
                "from_account": self.bank.id,
                "to_account": usd_account.id,
                "amount_paise": 10000,
                "transfer_date": timezone.now().isoformat(),
            },
            format="json",
        )

        self.assertEqual(response.status_code, 400)

    def test_transfer_update(self):
        response = self.create_transfer(20000)

        self.assertEqual(response.status_code, 201)

        transfer_id = response.data["id"]

        update_response = self.client.patch(
            f"{self.transfer_url}{transfer_id}/",
            {
                "amount_paise": 15000,
                "note": "Updated automated test",
            },
            format="json",
        )

        self.assertEqual(update_response.status_code, 200)

        transfer = Transfer.objects.get(id=transfer_id)

        self.assertEqual(transfer.amount_paise, 15000)

        self.assertEqual(
            get_account_balance_paise(self.bank),
            85000,
        )

        self.assertEqual(
            get_account_balance_paise(self.cash),
            15000,
        )

    def test_transfer_delete_preserves_history_and_restores_balances(self):
        response = self.create_transfer(20000)

        self.assertEqual(response.status_code, 201)

        transfer_id = response.data["id"]

        delete_response = self.client.delete(
            f"{self.transfer_url}{transfer_id}/"
        )

        self.assertEqual(delete_response.status_code, 204)

        transfer = Transfer.objects.get(id=transfer_id)

        self.assertTrue(transfer.is_voided)
        self.assertIsNotNone(transfer.voided_at)
        self.assertTrue(transfer.void_reason)

        self.assertEqual(
            get_account_balance_paise(self.bank),
            100000,
        )

        self.assertEqual(
            get_account_balance_paise(self.cash),
            0,
        )

    def test_already_voided_transfer_cannot_be_voided_again(self):
        response = self.create_transfer(20000)

        transfer_id = response.data["id"]

        first_delete = self.client.delete(
            f"{self.transfer_url}{transfer_id}/"
        )

        self.assertEqual(first_delete.status_code, 204)

        second_delete = self.client.delete(
            f"{self.transfer_url}{transfer_id}/"
        )

        self.assertEqual(second_delete.status_code, 400)

        self.assertEqual(
            get_account_balance_paise(self.bank),
            100000,
        )

    def test_voided_transfer_cannot_be_updated(self):
        response = self.create_transfer(20000)

        transfer_id = response.data["id"]

        self.client.delete(
            f"{self.transfer_url}{transfer_id}/"
        )

        update_response = self.client.patch(
            f"{self.transfer_url}{transfer_id}/",
            {
                "amount_paise": 10000,
            },
            format="json",
        )

        self.assertEqual(update_response.status_code, 400)


class TransactionVoidAPITests(TestCase):

    def setUp(self):
        self.client = APIClient()

        self.user = User.objects.create_user(
            username="finora_void_user",
            email="finora_void_user@example.com",
            password="TestPassword123!",
        )

        self.account = Account.objects.create(
            user=self.user,
            name="Void Test Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        self.client.force_authenticate(user=self.user)

        self.transaction_url = "/api/transactions/"

    def create_transaction(self, transaction_type="expense"):
        return Transaction.objects.create(
            user=self.user,
            account=self.account,
            transaction_type=transaction_type,
            amount_paise=20000,
            title="Void Test Transaction",
            transaction_date=timezone.now(),
        )

    def test_expense_void_restores_account_balance(self):
        transaction = self.create_transaction("expense")

        self.assertEqual(
            get_account_balance_paise(self.account),
            80000,
        )

        response = self.client.delete(
            f"{self.transaction_url}{transaction.id}/"
        )

        self.assertEqual(response.status_code, 204)

        transaction.refresh_from_db()

        self.assertTrue(transaction.is_voided)
        self.assertIsNotNone(transaction.voided_at)

        self.assertEqual(
            get_account_balance_paise(self.account),
            100000,
        )

    def test_income_void_removes_income_from_balance(self):
        transaction = self.create_transaction("income")

        self.assertEqual(
            get_account_balance_paise(self.account),
            120000,
        )

        response = self.client.delete(
            f"{self.transaction_url}{transaction.id}/"
        )

        self.assertEqual(response.status_code, 204)

        transaction.refresh_from_db()

        self.assertTrue(transaction.is_voided)

        self.assertEqual(
            get_account_balance_paise(self.account),
            100000,
        )

    def test_voided_transaction_cannot_be_voided_again(self):
        transaction = self.create_transaction("expense")

        first_response = self.client.delete(
            f"{self.transaction_url}{transaction.id}/"
        )

        self.assertEqual(first_response.status_code, 204)

        second_response = self.client.delete(
            f"{self.transaction_url}{transaction.id}/"
        )

        self.assertEqual(second_response.status_code, 400)

    def test_voided_transaction_cannot_be_updated(self):
        transaction = self.create_transaction("expense")

        self.client.delete(
            f"{self.transaction_url}{transaction.id}/"
        )

        response = self.client.patch(
            f"{self.transaction_url}{transaction.id}/",
            {
                "title": "Updated voided transaction",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 400)

    def test_voided_transaction_remains_in_database(self):
        transaction = self.create_transaction("expense")

        response = self.client.delete(
            f"{self.transaction_url}{transaction.id}/"
        )

        self.assertEqual(response.status_code, 204)

        self.assertTrue(
            Transaction.objects.filter(
                id=transaction.id,
                is_voided=True,
            ).exists()
        )


class TransactionAPISecurityTests(TestCase):

    def setUp(self):
        self.user1 = User.objects.create_user(
            username="transaction_user1",
            email="transaction_user1@example.com",
            password="TestPassword123!",
        )

        self.user2 = User.objects.create_user(
            username="transaction_user2",
            email="transaction_user2@example.com",
            password="TestPassword123!",
        )

        self.account1 = Account.objects.create(
            user=self.user1,
            name="User 1 Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        self.account2 = Account.objects.create(
            user=self.user2,
            name="User 2 Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        self.transaction1 = Transaction.objects.create(
            user=self.user1,
            account=self.account1,
            transaction_type="expense",
            amount_paise=10000,
            title="User 1 Expense",
            transaction_date=timezone.now(),
        )

        self.transaction2 = Transaction.objects.create(
            user=self.user2,
            account=self.account2,
            transaction_type="expense",
            amount_paise=20000,
            title="User 2 Expense",
            transaction_date=timezone.now(),
        )

        self.client = APIClient()

        self.list_url = "/api/transactions/"

        self.detail_url = (
            f"/api/transactions/{self.transaction2.id}/"
        )

    def test_unauthenticated_user_cannot_view_transactions(self):
        response = self.client.get(self.list_url)

        self.assertEqual(response.status_code, 401)

    def test_unauthenticated_user_cannot_create_transaction(self):
        response = self.client.post(
            self.list_url,
            {},
            format="json",
        )

        self.assertEqual(response.status_code, 401)

    def test_user_can_only_see_own_transactions(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.get(self.list_url)

        self.assertEqual(response.status_code, 200)

        results = response.data.get(
            "results",
            response.data,
        )

        transaction_ids = [
            item["id"] for item in results
        ]

        self.assertIn(
            self.transaction1.id,
            transaction_ids,
        )

        self.assertNotIn(
            self.transaction2.id,
            transaction_ids,
        )

    def test_user_cannot_view_other_users_transaction(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.get(self.detail_url)

        self.assertEqual(response.status_code, 404)

    def test_user_cannot_update_other_users_transaction(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.patch(
            self.detail_url,
            {
                "title": "Hacked Transaction",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 404)

        self.transaction2.refresh_from_db()

        self.assertEqual(
            self.transaction2.title,
            "User 2 Expense",
        )

    def test_user_cannot_delete_other_users_transaction(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.delete(self.detail_url)

        self.assertEqual(response.status_code, 404)

        self.assertTrue(
            Transaction.objects.filter(
                id=self.transaction2.id
            ).exists()
        )

    def test_user_cannot_create_transaction_using_other_users_account(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.post(
            self.list_url,
            {
                "account": self.account2.id,
                "transaction_type": "expense",
                "amount_paise": 5000,
                "title": "Unauthorized Expense",
                "transaction_date": timezone.now().isoformat(),
            },
            format="json",
        )

        self.assertEqual(response.status_code, 400)

class TransactionAuditIntegrationTests(TestCase):

    def setUp(self):
        self.client = APIClient()

        self.user = User.objects.create_user(
            username="finora_transaction_audit",
            email="finora_transaction_audit@example.com",
            password="TestPassword123!",
        )

        self.account = Account.objects.create(
            user=self.user,
            name="Audit Transaction Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        self.client.force_authenticate(user=self.user)

        self.transaction_url = "/api/transactions/"
        self.transfer_url = "/api/transactions/transfers/"

    def create_transaction(self):
        return self.client.post(
            self.transaction_url,
            {
                "account": self.account.id,
                "transaction_type": "expense",
                "amount_paise": 10000,
                "title": "Audit Test Expense",
                "transaction_date": timezone.now().isoformat(),
            },
            format="json",
        )

    def create_transfer(self):
        destination = Account.objects.create(
            user=self.user,
            name="Audit Destination",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=0,
        )

        response = self.client.post(
            self.transfer_url,
            {
                "from_account": self.account.id,
                "to_account": destination.id,
                "amount_paise": 10000,
                "transfer_date": timezone.now().isoformat(),
                "note": "Audit test transfer",
            },
            format="json",
        )

        return response

    def test_transaction_create_update_and_void_are_audited(self):
        response = self.create_transaction()

        self.assertEqual(response.status_code, 201)

        transaction_id = response.data["id"]

        create_log = AuditLog.objects.get(
            user=self.user,
            action="create",
            model_name="transactions.Transaction",
            object_id=str(transaction_id),
        )

        self.assertEqual(
            create_log.after_data["title"],
            "Audit Test Expense",
        )

        update_response = self.client.patch(
            f"{self.transaction_url}{transaction_id}/",
            {"title": "Updated Audit Expense"},
            format="json",
        )

        self.assertEqual(update_response.status_code, 200)

        update_log = AuditLog.objects.get(
            user=self.user,
            action="update",
            model_name="transactions.Transaction",
            object_id=str(transaction_id),
        )

        self.assertEqual(
            update_log.before_data["title"],
            "Audit Test Expense",
        )

        self.assertEqual(
            update_log.after_data["title"],
            "Updated Audit Expense",
        )

        void_response = self.client.delete(
            f"{self.transaction_url}{transaction_id}/",
        )

        self.assertEqual(void_response.status_code, 204)

        void_log = AuditLog.objects.get(
            user=self.user,
            action="void",
            model_name="transactions.Transaction",
            object_id=str(transaction_id),
        )

        self.assertFalse(void_log.before_data["is_voided"])
        self.assertTrue(void_log.after_data["is_voided"])

    def test_transfer_create_update_and_void_are_audited(self):
        response = self.create_transfer()

        self.assertEqual(response.status_code, 201)

        transfer_id = response.data["id"]

        create_log = AuditLog.objects.get(
            user=self.user,
            action="create",
            model_name="transactions.Transfer",
            object_id=str(transfer_id),
        )

        self.assertEqual(
            create_log.after_data["amount_paise"],
            10000,
        )

        update_response = self.client.patch(
            f"{self.transfer_url}{transfer_id}/",
            {
                "amount_paise": 5000,
                "note": "Updated audit transfer",
            },
            format="json",
        )

        self.assertEqual(update_response.status_code, 200)

        update_log = AuditLog.objects.get(
            user=self.user,
            action="update",
            model_name="transactions.Transfer",
            object_id=str(transfer_id),
        )

        self.assertEqual(
            update_log.before_data["amount_paise"],
            10000,
        )

        self.assertEqual(
            update_log.after_data["amount_paise"],
            5000,
        )

        void_response = self.client.delete(
            f"{self.transfer_url}{transfer_id}/",
        )

        self.assertEqual(void_response.status_code, 204)

        void_log = AuditLog.objects.get(
            user=self.user,
            action="void",
            model_name="transactions.Transfer",
            object_id=str(transfer_id),
        )

        self.assertFalse(void_log.before_data["is_voided"])
        self.assertTrue(void_log.after_data["is_voided"])

class VoidReasonAPITests(TestCase):

    def setUp(self):
        self.client = APIClient()

        self.user = User.objects.create_user(
            username="finora_void_reason_user",
            email="finora_void_reason@example.com",
            password="TestPassword123!",
        )

        self.bank = Account.objects.create(
            user=self.user,
            name="Void Reason Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=200000,
        )

        self.cash = Account.objects.create(
            user=self.user,
            name="Void Reason Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=0,
        )

        self.client.force_authenticate(user=self.user)

        self.transaction_url = "/api/transactions/"
        self.transfer_url = "/api/transactions/transfers/"

    def test_transaction_custom_void_reason_is_saved(self):
        response = self.client.post(
            self.transaction_url,
            {
                "account": self.bank.id,
                "transaction_type": "expense",
                "amount_paise": 10000,
                "title": "Reason Test Expense",
                "transaction_date": timezone.now().isoformat(),
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        transaction_id = response.data["id"]

        void_response = self.client.delete(
            f"{self.transaction_url}{transaction_id}/",
            {"reason": "Duplicate entry"},
            format="json",
        )

        self.assertEqual(void_response.status_code, 204)

        transaction = Transaction.objects.get(id=transaction_id)
        self.assertTrue(transaction.is_voided)
        self.assertEqual(transaction.void_reason, "Duplicate entry")

        audit_log = AuditLog.objects.get(
            user=self.user,
            action="void",
            model_name="transactions.Transaction",
            object_id=str(transaction_id),
        )

        self.assertEqual(audit_log.reason, "Duplicate entry")

    def test_transaction_default_void_reason_is_saved(self):
        transaction = Transaction.objects.create(
            user=self.user,
            account=self.bank,
            transaction_type="expense",
            amount_paise=10000,
            title="Default Reason Test",
            transaction_date=timezone.now(),
        )

        response = self.client.delete(
            f"{self.transaction_url}{transaction.id}/"
        )

        self.assertEqual(response.status_code, 204)

        transaction.refresh_from_db()
        self.assertEqual(transaction.void_reason, "Voided by user")

    def test_transfer_custom_void_reason_is_saved(self):
        response = self.client.post(
            self.transfer_url,
            {
                "from_account": self.bank.id,
                "to_account": self.cash.id,
                "amount_paise": 10000,
                "transfer_date": timezone.now().isoformat(),
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        transfer_id = response.data["id"]

        void_response = self.client.delete(
            f"{self.transfer_url}{transfer_id}/",
            {"reason": "Incorrect transfer"},
            format="json",
        )

        self.assertEqual(void_response.status_code, 204)

        transfer = Transfer.objects.get(id=transfer_id)
        self.assertTrue(transfer.is_voided)
        self.assertEqual(transfer.void_reason, "Incorrect transfer")

        audit_log = AuditLog.objects.get(
            user=self.user,
            action="void",
            model_name="transactions.Transfer",
            object_id=str(transfer_id),
        )

        self.assertEqual(audit_log.reason, "Incorrect transfer")

    def test_void_reason_is_visible_in_transaction_api(self):
        transaction = Transaction.objects.create(
            user=self.user,
            account=self.bank,
            transaction_type="expense",
            amount_paise=10000,
            title="Visible Void Reason",
            transaction_date=timezone.now(),
        )

        self.client.delete(
            f"{self.transaction_url}{transaction.id}/",
            {"reason": "Testing visibility"},
            format="json",
        )

        detail_response = self.client.get(
            f"{self.transaction_url}{transaction.id}/"
        )

        self.assertEqual(detail_response.status_code, 200)
        self.assertTrue(detail_response.data["is_voided"])
        self.assertIsNotNone(detail_response.data["voided_at"])
        self.assertEqual(
            detail_response.data["void_reason"],
            "Testing visibility",
        )
class IdempotencyAPITests(TestCase):

    def setUp(self):
        self.client = APIClient()

        self.user = User.objects.create_user(
            username="finora_idempotency_user",
            email="finora_idempotency@example.com",
            password="TestPassword123!",
        )

        self.bank = Account.objects.create(
            user=self.user,
            name="Idempotency Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=500000,
        )

        self.cash = Account.objects.create(
            user=self.user,
            name="Idempotency Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=0,
        )

        self.client.force_authenticate(user=self.user)

        self.transaction_url = "/api/transactions/"
        self.transfer_url = "/api/transactions/transfers/"

    def test_duplicate_transaction_request_returns_original_response(self):
        payload = {
            "account": self.bank.id,
            "transaction_type": "expense",
            "amount_paise": 10000,
            "title": "Idempotent Expense",
            "transaction_date": timezone.now().isoformat(),
        }

        headers = {
            "HTTP_IDEMPOTENCY_KEY": "transaction-create-001",
        }

        first_response = self.client.post(
            self.transaction_url,
            payload,
            format="json",
            **headers,
        )

        second_response = self.client.post(
            self.transaction_url,
            payload,
            format="json",
            **headers,
        )

        self.assertEqual(first_response.status_code, 201)
        self.assertEqual(second_response.status_code, 201)

        self.assertEqual(
            first_response.data["id"],
            second_response.data["id"],
        )

        self.assertEqual(
            Transaction.objects.filter(
                user=self.user,
                title="Idempotent Expense",
            ).count(),
            1,
        )

        self.assertEqual(
            AuditLog.objects.filter(
                user=self.user,
                action="create",
                model_name="transactions.Transaction",
            ).count(),
            1,
        )

    def test_same_transaction_key_with_different_payload_returns_conflict(self):
        headers = {
            "HTTP_IDEMPOTENCY_KEY": "transaction-create-002",
        }

        first_response = self.client.post(
            self.transaction_url,
            {
                "account": self.bank.id,
                "transaction_type": "expense",
                "amount_paise": 10000,
                "title": "First Expense",
                "transaction_date": timezone.now().isoformat(),
            },
            format="json",
            **headers,
        )

        second_response = self.client.post(
            self.transaction_url,
            {
                "account": self.bank.id,
                "transaction_type": "expense",
                "amount_paise": 20000,
                "title": "Different Expense",
                "transaction_date": timezone.now().isoformat(),
            },
            format="json",
            **headers,
        )

        self.assertEqual(first_response.status_code, 201)
        self.assertEqual(second_response.status_code, 409)

        self.assertEqual(
            Transaction.objects.filter(user=self.user).count(),
            1,
        )

    def test_duplicate_transfer_request_returns_original_response(self):
        payload = {
            "from_account": self.bank.id,
            "to_account": self.cash.id,
            "amount_paise": 25000,
            "transfer_date": timezone.now().isoformat(),
            "note": "Idempotent transfer",
        }

        headers = {
            "HTTP_IDEMPOTENCY_KEY": "transfer-create-001",
        }

        first_response = self.client.post(
            self.transfer_url,
            payload,
            format="json",
            **headers,
        )

        second_response = self.client.post(
            self.transfer_url,
            payload,
            format="json",
            **headers,
        )

        self.assertEqual(first_response.status_code, 201)
        self.assertEqual(second_response.status_code, 201)

        self.assertEqual(
            first_response.data["id"],
            second_response.data["id"],
        )

        self.assertEqual(
            Transfer.objects.filter(user=self.user).count(),
            1,
        )

        self.assertEqual(
            get_account_balance_paise(self.bank),
            475000,
        )

        self.assertEqual(
            get_account_balance_paise(self.cash),
            25000,
        )

    def test_same_key_can_be_used_on_different_create_endpoints(self):
        key = "shared-create-key-001"

        transaction_response = self.client.post(
            self.transaction_url,
            {
                "account": self.bank.id,
                "transaction_type": "expense",
                "amount_paise": 10000,
                "title": "Endpoint Scope Test",
                "transaction_date": timezone.now().isoformat(),
            },
            format="json",
            HTTP_IDEMPOTENCY_KEY=key,
        )

        transfer_response = self.client.post(
            self.transfer_url,
            {
                "from_account": self.bank.id,
                "to_account": self.cash.id,
                "amount_paise": 20000,
                "transfer_date": timezone.now().isoformat(),
            },
            format="json",
            HTTP_IDEMPOTENCY_KEY=key,
        )

        self.assertEqual(transaction_response.status_code, 201)
        self.assertEqual(transfer_response.status_code, 201)

        self.assertEqual(
            Transaction.objects.filter(user=self.user).count(),
            1,
        )

        self.assertEqual(
            Transfer.objects.filter(user=self.user).count(),
            1,
        )
