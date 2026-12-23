
from django.conf import settings
from django.db import models
from django.db.models import Q
from django.utils import timezone

from accounts.models import Account


class LedgerAccount(models.Model):

    ACCOUNT_TYPES = [
        ("asset", "Asset"),
        ("liability", "Liability"),
        ("equity", "Equity"),
        ("income", "Income"),
        ("expense", "Expense"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="ledger_accounts",
    )

    account = models.OneToOneField(
        Account,
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="ledger_account",
    )

    code = models.CharField(max_length=30)
    name = models.CharField(max_length=100)

    account_type = models.CharField(
        max_length=20,
        choices=ACCOUNT_TYPES,
    )

    currency_code = models.CharField(
        max_length=3,
        default="INR",
    )

    is_system = models.BooleanField(default=False)
    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["code"]
        constraints = [
            models.UniqueConstraint(
                fields=["user", "code", "currency_code"],
                name="unique_ledger_code_currency_per_user",
            ),
        ]

    def __str__(self):
        return f"{self.code} - {self.name}"


class JournalEntry(models.Model):

    STATUS_CHOICES = [
        ("draft", "Draft"),
        ("posted", "Posted"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="journal_entries",
    )

    description = models.CharField(max_length=255)

    currency_code = models.CharField(
        max_length=3,
        default="INR",
    )

    entry_date = models.DateTimeField(default=timezone.now)

    status = models.CharField(
        max_length=10,
        choices=STATUS_CHOICES,
        default="draft",
    )

    source_type = models.CharField(
        max_length=50,
        blank=True,
    )

    source_id = models.CharField(
        max_length=100,
        blank=True,
    )

    reversal_of = models.OneToOneField(
        "self",
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="reversal_entry",
    )

    created_at = models.DateTimeField(auto_now_add=True)
    posted_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-entry_date", "-id"]
        constraints = [
            models.UniqueConstraint(
                fields=["user", "source_type", "source_id"],
                condition=~Q(source_type=""),
                name="unique_journal_source_per_user",
            ),
        ]

    def save(self, *args, **kwargs):

        if self.pk:
            old_status = (
                JournalEntry.objects
                .filter(pk=self.pk)
                .values_list("status", flat=True)
                .first()
            )

            if old_status == "posted":
                raise ValueError(
                    "Posted journal entries cannot be modified."
                )

        super().save(*args, **kwargs)

    def delete(self, *args, **kwargs):

        current_status = (
            JournalEntry.objects
            .filter(pk=self.pk)
            .values_list("status", flat=True)
            .first()
        )

        if current_status == "posted":
            raise ValueError(
                "Posted journal entries cannot be deleted."
            )

        return super().delete(*args, **kwargs)

    def __str__(self):
        return f"Journal #{self.pk} - {self.description}"


class JournalLine(models.Model):

    entry = models.ForeignKey(
        JournalEntry,
        on_delete=models.PROTECT,
        related_name="lines",
    )

    ledger_account = models.ForeignKey(
        LedgerAccount,
        on_delete=models.PROTECT,
        related_name="journal_lines",
    )

    debit_paise = models.BigIntegerField(default=0)
    credit_paise = models.BigIntegerField(default=0)

    description = models.CharField(
        max_length=255,
        blank=True,
    )

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["id"]
        constraints = [
            models.CheckConstraint(
                condition=(
                    Q(debit_paise__gte=0)
                    & Q(credit_paise__gte=0)
                ),
                name="journal_line_amounts_nonnegative",
            ),
            models.CheckConstraint(
                condition=(
                    (
                        Q(debit_paise__gt=0)
                        & Q(credit_paise=0)
                    )
                    |
                    (
                        Q(credit_paise__gt=0)
                        & Q(debit_paise=0)
                    )
                ),
                name="journal_line_exactly_one_side",
            ),
        ]

    def save(self, *args, **kwargs):

        current_status = (
            JournalEntry.objects
            .filter(pk=self.entry_id)
            .values_list("status", flat=True)
            .first()
        )

        if current_status == "posted":
            raise ValueError(
                "Lines of posted journal entries cannot be modified."
            )

        super().save(*args, **kwargs)

    def delete(self, *args, **kwargs):

        current_status = (
            JournalEntry.objects
            .filter(pk=self.entry_id)
            .values_list("status", flat=True)
            .first()
        )

        if current_status == "posted":
            raise ValueError(
                "Lines of posted journal entries cannot be deleted."
            )

        return super().delete(*args, **kwargs)

    def __str__(self):
        return (
            f"{self.ledger_account.name}: "
            f"Dr {self.debit_paise} / Cr {self.credit_paise}"
        )
