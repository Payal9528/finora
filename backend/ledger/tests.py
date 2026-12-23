
from django.contrib.auth import get_user_model
from django.core.exceptions import ValidationError
from django.test import TestCase

from ledger.models import LedgerAccount, JournalEntry
from ledger.services import (
    create_journal_entry,
    add_journal_line,
    post_journal_entry,
    reverse_journal_entry,
    create_default_chart_of_accounts,
)


User = get_user_model()


class LedgerServiceTests(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            username="ledger_user",
            email="ledger@example.com",
            password="TestPassword123!",
        )

        self.other_user = User.objects.create_user(
            username="other_ledger_user",
            email="otherledger@example.com",
            password="TestPassword123!",
        )

        self.bank = LedgerAccount.objects.create(
            user=self.user,
            code="1001",
            name="Bank",
            account_type="asset",
            currency_code="INR",
        )

        self.expense = LedgerAccount.objects.create(
            user=self.user,
            code="5001",
            name="Food Expense",
            account_type="expense",
            currency_code="INR",
        )

        self.usd_account = LedgerAccount.objects.create(
            user=self.user,
            code="1002",
            name="USD Bank",
            account_type="asset",
            currency_code="USD",
        )

        self.other_bank = LedgerAccount.objects.create(
            user=self.other_user,
            code="1001",
            name="Other User Bank",
            account_type="asset",
            currency_code="INR",
        )

    def create_expense_entry(self):
        entry = create_journal_entry(
            user=self.user,
            currency_code="INR",
            description="Food expense",
        )

        add_journal_line(
            entry,
            self.expense,
            debit_paise=50000,
        )

        add_journal_line(
            entry,
            self.bank,
            credit_paise=50000,
        )

        return entry

    def test_balanced_journal_can_be_posted(self):
        entry = self.create_expense_entry()

        posted = post_journal_entry(entry, self.user)

        self.assertEqual(posted.status, "posted")
        self.assertIsNotNone(posted.posted_at)

    def test_unbalanced_journal_is_rejected(self):
        entry = create_journal_entry(
            user=self.user,
            currency_code="INR",
            description="Unbalanced entry",
        )

        add_journal_line(
            entry,
            self.expense,
            debit_paise=50000,
        )

        add_journal_line(
            entry,
            self.bank,
            credit_paise=40000,
        )

        with self.assertRaises(ValidationError):
            post_journal_entry(entry, self.user)

        entry.refresh_from_db()
        self.assertEqual(entry.status, "draft")

    def test_single_line_journal_is_rejected(self):
        entry = create_journal_entry(
            user=self.user,
            currency_code="INR",
            description="Single line",
        )

        add_journal_line(
            entry,
            self.expense,
            debit_paise=50000,
        )

        with self.assertRaises(ValidationError):
            post_journal_entry(entry, self.user)

    def test_other_users_ledger_account_is_rejected(self):
        entry = create_journal_entry(
            user=self.user,
            currency_code="INR",
            description="Cross-user test",
        )

        with self.assertRaises(ValidationError):
            add_journal_line(
                entry,
                self.other_bank,
                debit_paise=50000,
            )

    def test_different_currency_account_is_rejected(self):
        entry = create_journal_entry(
            user=self.user,
            currency_code="INR",
            description="Currency test",
        )

        with self.assertRaises(ValidationError):
            add_journal_line(
                entry,
                self.usd_account,
                debit_paise=50000,
            )

    def test_zero_amount_line_is_rejected(self):
        entry = create_journal_entry(
            user=self.user,
            currency_code="INR",
            description="Zero amount test",
        )

        with self.assertRaises(ValidationError):
            add_journal_line(
                entry,
                self.bank,
                debit_paise=0,
                credit_paise=0,
            )

    def test_negative_amount_line_is_rejected(self):
        entry = create_journal_entry(
            user=self.user,
            currency_code="INR",
            description="Negative amount test",
        )

        with self.assertRaises(ValidationError):
            add_journal_line(
                entry,
                self.bank,
                debit_paise=-100,
            )

    def test_posted_entry_cannot_be_modified(self):
        entry = self.create_expense_entry()
        post_journal_entry(entry, self.user)

        entry.description = "Changed description"

        with self.assertRaises(ValueError):
            entry.save()

    def test_posted_entry_cannot_be_deleted(self):
        entry = self.create_expense_entry()
        post_journal_entry(entry, self.user)

        with self.assertRaises(ValueError):
            entry.delete()

    def test_posted_line_cannot_be_modified(self):
        entry = self.create_expense_entry()
        post_journal_entry(entry, self.user)

        line = getattr(entry, "lines").first()
        line.description = "Changed line"

        with self.assertRaises(ValueError):
            line.save()

    def test_posted_line_cannot_be_deleted(self):
        entry = self.create_expense_entry()
        post_journal_entry(entry, self.user)

        line = getattr(entry, "lines").first()

        with self.assertRaises(ValueError):
            line.delete()

    def test_posted_entry_can_be_reversed(self):
        original = self.create_expense_entry()
        post_journal_entry(original, self.user)

        reversal = reverse_journal_entry(
            original,
            self.user,
        )

        self.assertEqual(reversal.status, "posted")
        self.assertEqual(reversal.reversal_of_id, original.id)

        original_debit = sum(
            line.debit_paise for line in getattr(original, "lines").all()
        )
        original_credit = sum(
            line.credit_paise for line in getattr(original, "lines").all()
        )

        reversal_debit = sum(
            line.debit_paise for line in getattr(reversal, "lines").all()
        )
        reversal_credit = sum(
            line.credit_paise for line in getattr(reversal, "lines").all()
        )

        self.assertEqual(original_debit, reversal_credit)
        self.assertEqual(original_credit, reversal_debit)

    def test_entry_cannot_be_reversed_twice(self):
        original = self.create_expense_entry()
        post_journal_entry(original, self.user)

        reverse_journal_entry(original, self.user)

        with self.assertRaises(ValidationError):
            reverse_journal_entry(original, self.user)

    def test_user_cannot_reverse_another_users_entry(self):
        original = self.create_expense_entry()
        post_journal_entry(original, self.user)

        with self.assertRaises(JournalEntry.DoesNotExist):
            reverse_journal_entry(original, self.other_user)


class DefaultChartOfAccountsTests(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            username="chart_user",
            email="chart@example.com",
            password="TestPassword123!",
        )

        self.other_user = User.objects.create_user(
            username="chart_other_user",
            email="chartother@example.com",
            password="TestPassword123!",
        )

    def test_default_chart_creates_eight_accounts(self):
        chart = create_default_chart_of_accounts(self.user)

        self.assertEqual(len(chart), 8)

        self.assertEqual(
            LedgerAccount.objects.filter(
                user=self.user,
                currency_code="INR",
            ).count(),
            8,
        )

        self.assertEqual(chart["1001"].name, "Cash")
        self.assertEqual(chart["2001"].account_type, "liability")
        self.assertEqual(chart["4001"].account_type, "income")
        self.assertEqual(chart["5001"].account_type, "expense")

    def test_default_chart_is_idempotent(self):
        first_chart = create_default_chart_of_accounts(self.user)
        second_chart = create_default_chart_of_accounts(self.user)

        self.assertEqual(len(first_chart), 8)
        self.assertEqual(len(second_chart), 8)

        self.assertEqual(
            LedgerAccount.objects.filter(user=self.user).count(),
            8,
        )

        self.assertEqual(
            first_chart["1001"].id,
            second_chart["1001"].id,
        )

    def test_default_chart_is_isolated_between_users(self):
        create_default_chart_of_accounts(self.user)
        create_default_chart_of_accounts(self.other_user)

        self.assertEqual(
            LedgerAccount.objects.filter(user=self.user).count(),
            8,
        )

        self.assertEqual(
            LedgerAccount.objects.filter(user=self.other_user).count(),
            8,
        )

    def test_currency_code_is_normalized(self):
        chart = create_default_chart_of_accounts(
            self.user,
            currency_code="usd",
        )

        self.assertEqual(chart["1001"].currency_code, "USD")

        self.assertEqual(
            LedgerAccount.objects.filter(
                user=self.user,
                currency_code="USD",
            ).count(),
            8,
        )

    def test_invalid_currency_is_rejected(self):
        with self.assertRaises(ValidationError):
            create_default_chart_of_accounts(
                self.user,
                currency_code="INVALID",
            )

    def test_conflicting_account_code_is_rejected(self):
        LedgerAccount.objects.create(
            user=self.user,
            code="1001",
            name="My Custom Account",
            account_type="asset",
            currency_code="INR",
            is_system=False,
        )

        with self.assertRaises(ValidationError):
            create_default_chart_of_accounts(self.user)
