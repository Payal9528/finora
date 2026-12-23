
from django.core.exceptions import ValidationError
from django.db import transaction
from django.utils import timezone

from .models import LedgerAccount, JournalEntry, JournalLine


DEFAULT_CHART_OF_ACCOUNTS = [
    {
        "code": "1001",
        "name": "Cash",
        "account_type": "asset",
    },
    {
        "code": "1002",
        "name": "Bank",
        "account_type": "asset",
    },
    {
        "code": "1003",
        "name": "Wallet / UPI",
        "account_type": "asset",
    },
    {
        "code": "2001",
        "name": "Credit Card Payable",
        "account_type": "liability",
    },
    {
        "code": "3001",
        "name": "Opening Balance Equity",
        "account_type": "equity",
    },
    {
        "code": "3002",
        "name": "Balance Adjustment",
        "account_type": "equity",
    },
    {
        "code": "4001",
        "name": "General Income",
        "account_type": "income",
    },
    {
        "code": "5001",
        "name": "General Expenses",
        "account_type": "expense",
    },
]


@transaction.atomic
def create_default_chart_of_accounts(user, currency_code="INR"):
    """
    Create default ledger accounts for a user.

    Safe to call multiple times.
    Does not create duplicate accounts.
    """

    if not isinstance(currency_code, str):
        raise ValidationError("Invalid currency code.")

    currency_code = currency_code.strip().upper()

    if len(currency_code) != 3 or not currency_code.isalpha():
        raise ValidationError("Invalid currency code.")

    chart = {}

    for item in DEFAULT_CHART_OF_ACCOUNTS:

        account, created = LedgerAccount.objects.get_or_create(
            user=user,
            code=item["code"],
            currency_code=currency_code,
            defaults={
                "name": item["name"],
                "account_type": item["account_type"],
                "is_system": True,
                "is_active": True,
            },
        )

        if not created:
            if (
                account.name != item["name"]
                or account.account_type != item["account_type"]
                or not account.is_system
            ):
                raise ValidationError(
                    f"Account code {item['code']} already exists "
                    "with different account details."
                )

            if not account.is_active:
                raise ValidationError(
                    f"Default account {item['code']} is inactive."
                )

        chart[item["code"]] = account

    return chart


@transaction.atomic
def create_journal_entry(
    user,
    currency_code,
    description,
    entry_date=None,
    source_type="",
    source_id="",
    reversal_of=None,
):
    if not currency_code or len(currency_code) != 3:
        raise ValidationError("Invalid currency code.")

    return JournalEntry.objects.create(
        user=user,
        currency_code=currency_code.upper(),
        description=description,
        entry_date=entry_date or timezone.now(),
        source_type=source_type,
        source_id=str(source_id) if source_id else "",
        reversal_of=reversal_of,
    )


@transaction.atomic
def add_journal_line(
    entry,
    ledger_account,
    debit_paise=0,
    credit_paise=0,
    description="",
):
    entry = JournalEntry.objects.select_for_update().get(
        pk=entry.pk
    )

    if entry.status != "draft":
        raise ValidationError(
            "Cannot add lines to a posted journal entry."
        )

    if ledger_account.user_id != entry.user_id:
        raise ValidationError(
            "Ledger account does not belong to this user."
        )

    if ledger_account.currency_code != entry.currency_code:
        raise ValidationError(
            "Journal and ledger account currencies must match."
        )

    debit_paise = int(debit_paise)
    credit_paise = int(credit_paise)

    if debit_paise < 0 or credit_paise < 0:
        raise ValidationError("Amounts cannot be negative.")

    if (debit_paise > 0) == (credit_paise > 0):
        raise ValidationError(
            "Provide either a positive debit or a positive credit."
        )

    if not ledger_account.is_active:
        raise ValidationError("Ledger account is inactive.")

    return JournalLine.objects.create(
        entry=entry,
        ledger_account=ledger_account,
        debit_paise=debit_paise,
        credit_paise=credit_paise,
        description=description,
    )


@transaction.atomic
def post_journal_entry(entry, user):
    entry = (
        JournalEntry.objects
        .select_for_update()
        .get(pk=entry.pk, user=user)
    )

    if entry.status != "draft":
        raise ValidationError(
            "Only draft journal entries can be posted."
        )

    lines = list(
        JournalLine.objects
        .select_related("ledger_account")
        .filter(entry=entry)
    )

    if len(lines) < 2:
        raise ValidationError(
            "A journal entry requires at least two lines."
        )

    total_debit = 0
    total_credit = 0

    for line in lines:
        account = line.ledger_account

        if account.user_id != user.id:
            raise ValidationError(
                "Journal contains another user's ledger account."
            )

        if account.currency_code != entry.currency_code:
            raise ValidationError(
                "Journal contains a different currency."
            )

        if not account.is_active:
            raise ValidationError(
                "Journal contains an inactive ledger account."
            )

        total_debit += line.debit_paise
        total_credit += line.credit_paise

    if total_debit <= 0 or total_credit <= 0:
        raise ValidationError(
            "Journal must contain debit and credit amounts."
        )

    if total_debit != total_credit:
        raise ValidationError({
            "journal": (
                f"Unbalanced journal. Debit: {total_debit}, "
                f"Credit: {total_credit}."
            )
        })

    entry.status = "posted"
    entry.posted_at = timezone.now()
    entry.save(update_fields=["status", "posted_at"])

    return entry


@transaction.atomic
def reverse_journal_entry(
    entry,
    user,
    description=None,
    entry_date=None,
):
    original = (
        JournalEntry.objects
        .select_for_update()
        .get(pk=entry.pk, user=user)
    )

    if original.status != "posted":
        raise ValidationError(
            "Only posted entries can be reversed."
        )

    if hasattr(original, "reversal_entry"):
        raise ValidationError(
            "This journal entry has already been reversed."
        )

    reversal = create_journal_entry(
        user=user,
        currency_code=original.currency_code,
        description=(
            description or f"Reversal of journal #{original.pk}"
        ),
        entry_date=entry_date,
        source_type="reversal",
        source_id=original.pk,
        reversal_of=original,
    )

    original_lines = original.lines.select_related(
        "ledger_account"
    ).all()

    for line in original_lines:
        add_journal_line(
            entry=reversal,
            ledger_account=line.ledger_account,
            debit_paise=line.credit_paise,
            credit_paise=line.debit_paise,
            description=f"Reversal: {line.description}",
        )

    return post_journal_entry(reversal, user)
