
from django.contrib.auth import get_user_model
from django.test import TestCase

from rest_framework.test import APIClient

from accounts.models import Account, AccountAdjustment
from ledger.models import LedgerAccount, JournalEntry, JournalLine


User = get_user_model()


class AccountLedgerIntegrationTests(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            username="ledger_integration_user",
            email="ledger_integration@example.com",
            password="TestPassword123!",
        )

        self.client = APIClient()
        self.client.force_authenticate(user=self.user)

    def test_account_creation_creates_ledger_mapping(self):
        response = self.client.post(
            "/api/accounts/",
            {
                "name": "Integration Bank",
                "account_type": "bank",
                "currency_code": "INR",
                "opening_balance_paise": 100000,
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)

        account = Account.objects.get(
            pk=response.data["id"],
            user=self.user,
        )

        ledger_account = LedgerAccount.objects.get(
            account=account,
        )

        self.assertEqual(ledger_account.user, self.user)
        self.assertEqual(ledger_account.account_type, "asset")
        self.assertEqual(ledger_account.currency_code, "INR")

        entry = JournalEntry.objects.get(
            user=self.user,
            source_type="account_opening",
            source_id=str(account.pk),
        )

        self.assertEqual(entry.status, "posted")

        lines = list(entry.lines.all())

        self.assertEqual(len(lines), 2)
        self.assertEqual(
            sum(line.debit_paise for line in lines),
            100000,
        )
        self.assertEqual(
            sum(line.credit_paise for line in lines),
            100000,
        )

    def test_zero_opening_balance_creates_no_opening_journal(self):
        response = self.client.post(
            "/api/accounts/",
            {
                "name": "Zero Balance Cash",
                "account_type": "cash",
                "currency_code": "INR",
                "opening_balance_paise": 0,
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)

        account_id = response.data["id"]

        self.assertTrue(
            LedgerAccount.objects.filter(
                account_id=account_id,
            ).exists()
        )

        self.assertFalse(
            JournalEntry.objects.filter(
                user=self.user,
                source_type="account_opening",
                source_id=str(account_id),
            ).exists()
        )

    def test_positive_adjustment_creates_balanced_journal(self):
        account = Account.objects.create(
            user=self.user,
            name="Adjustment Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        response = self.client.post(
            f"/api/accounts/{account.pk}/adjustments/",
            {
                "amount_paise": 20000,
                "reason": "Positive correction",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)

        adjustment = AccountAdjustment.objects.get(
            account=account,
            reason="Positive correction",
        )

        entry = JournalEntry.objects.get(
            user=self.user,
            source_type="account_adjustment",
            source_id=str(adjustment.pk),
        )

        self.assertEqual(entry.status, "posted")

        lines = list(entry.lines.all())

        self.assertEqual(
            sum(line.debit_paise for line in lines),
            20000,
        )
        self.assertEqual(
            sum(line.credit_paise for line in lines),
            20000,
        )

    def test_negative_adjustment_creates_balanced_journal(self):
        account = Account.objects.create(
            user=self.user,
            name="Negative Adjustment Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        response = self.client.post(
            f"/api/accounts/{account.pk}/adjustments/",
            {
                "amount_paise": -20000,
                "reason": "Negative correction",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201)

        adjustment = AccountAdjustment.objects.get(
            account=account,
            reason="Negative correction",
        )

        entry = JournalEntry.objects.get(
            user=self.user,
            source_type="account_adjustment",
            source_id=str(adjustment.pk),
        )

        self.assertEqual(entry.status, "posted")

        lines = list(entry.lines.all())

        self.assertEqual(
            sum(line.debit_paise for line in lines),
            20000,
        )
        self.assertEqual(
            sum(line.credit_paise for line in lines),
            20000,
        )

    def test_adjustment_failure_does_not_leave_partial_journal(self):
        account = Account.objects.create(
            user=self.user,
            name="Insufficient Cash",
            account_type="cash",
            currency_code="INR",
            opening_balance_paise=10000,
        )

        response = self.client.post(
            f"/api/accounts/{account.pk}/adjustments/",
            {
                "amount_paise": -20000,
                "reason": "Invalid correction",
            },
            format="json",
        )

        self.assertEqual(response.status_code, 400)

        self.assertFalse(
            AccountAdjustment.objects.filter(
                account=account,
            ).exists()
        )

        self.assertFalse(
            JournalEntry.objects.filter(
                user=self.user,
                source_type="account_adjustment",
            ).exists()
        )
