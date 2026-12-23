
from uuid import uuid4

from django.core.exceptions import ValidationError
from django.db import transaction
from django.db.models import Q

from ledger.models import JournalEntry
from ledger.services import (
    create_default_chart_of_accounts,
    create_journal_entry,
    add_journal_line,
    post_journal_entry,
    reverse_journal_entry,
)


def _get_latest_source_entry(user, source_types, object_id):
    object_id = str(object_id)

    return (
        JournalEntry.objects
        .filter(user=user, source_type__in=source_types)
        .filter(
            Q(source_id=object_id)
            | Q(source_id__startswith=f"{object_id}:")
        )
        .order_by("-id")
        .first()
    )


def _get_or_create_account_mapping(user, account):
    # Local import avoids the accounts.services <-> transactions.services
    # circular import.
    from accounts.services import create_account_ledger_mapping

    return create_account_ledger_mapping(user, account)


@transaction.atomic
def create_transaction_ledger_entry(transaction, revision=False):
    if transaction.transaction_type not in ("income", "expense"):
        raise ValidationError(
            "Only income and expense transactions can be posted here."
        )

    if transaction.pk is None or transaction.is_voided:
        raise ValidationError(
            "A saved, active transaction is required."
        )

    user = transaction.user
    account = transaction.account

    if account.user_id != user.id:
        raise ValidationError("Transaction account ownership is invalid.")

    if transaction.amount_paise <= 0:
        raise ValidationError("Transaction amount must be positive.")

    if not revision:
        existing = JournalEntry.objects.filter(
            user=user,
            source_type="transaction",
            source_id=str(transaction.pk),
        ).first()

        if existing:
            if existing.status != "posted":
                raise ValidationError(
                    "The existing transaction journal is not posted."
                )
            return existing

    ledger_account = _get_or_create_account_mapping(user, account)

    chart = create_default_chart_of_accounts(
        user,
        currency_code=account.currency_code,
    )

    if revision:
        source_type = "transaction_revision"
        source_id = f"{transaction.pk}:{uuid4().hex}"
    else:
        source_type = "transaction"
        source_id = str(transaction.pk)

    entry = create_journal_entry(
        user=user,
        currency_code=account.currency_code,
        description=(
            f"{transaction.transaction_type.title()}: "
            f"{transaction.title}"
        ),
        entry_date=transaction.transaction_date,
        source_type=source_type,
        source_id=source_id,
    )

    amount = transaction.amount_paise

    if transaction.transaction_type == "income":
        add_journal_line(
            entry,
            ledger_account,
            debit_paise=amount,
            description="Income received",
        )
        add_journal_line(
            entry,
            chart["4001"],
            credit_paise=amount,
            description="General income",
        )
    else:
        add_journal_line(
            entry,
            chart["5001"],
            debit_paise=amount,
            description="Expense recorded",
        )
        add_journal_line(
            entry,
            ledger_account,
            credit_paise=amount,
            description="Amount paid",
        )

    return post_journal_entry(entry, user)


@transaction.atomic
def reverse_transaction_ledger_entry(transaction, description=None):
    if transaction.pk is None:
        raise ValidationError("A saved transaction is required.")

    entry = _get_latest_source_entry(
        transaction.user,
        ("transaction", "transaction_revision"),
        transaction.pk,
    )

    # Backward compatibility for transactions created before ledger
    # integration was introduced.
    if entry is None:
        entry = create_transaction_ledger_entry(transaction)

    if entry.status != "posted":
        raise ValidationError(
            "The transaction's existing ledger entry is not posted."
        )

    if hasattr(entry, "reversal_entry"):
        raise ValidationError(
            "The latest transaction ledger entry is already reversed."
        )

    return reverse_journal_entry(
        entry,
        transaction.user,
        description=(
            description or f"Transaction #{transaction.pk} reversed"
        ),
    )


@transaction.atomic
def create_transfer_ledger_entry(transfer, revision=False):
    if transfer.pk is None or transfer.is_voided:
        raise ValidationError("A saved, active transfer is required.")

    user = transfer.user
    source = transfer.from_account
    destination = transfer.to_account

    if source.user_id != user.id or destination.user_id != user.id:
        raise ValidationError("Transfer account ownership is invalid.")

    if source.pk == destination.pk:
        raise ValidationError(
            "Source and destination must be different."
        )

    if source.currency_code != destination.currency_code:
        raise ValidationError("Transfer currencies must match.")

    if (
        source.account_type == "credit_card"
        or destination.account_type == "credit_card"
    ):
        raise ValidationError(
            "Credit card transfers are not supported."
        )

    if transfer.amount_paise <= 0:
        raise ValidationError("Transfer amount must be positive.")

    if not revision:
        existing = JournalEntry.objects.filter(
            user=user,
            source_type="transfer",
            source_id=str(transfer.pk),
        ).first()

        if existing:
            if existing.status != "posted":
                raise ValidationError(
                    "The existing transfer journal is not posted."
                )
            return existing

    source_ledger = _get_or_create_account_mapping(user, source)
    destination_ledger = _get_or_create_account_mapping(
        user,
        destination,
    )

    if revision:
        source_type = "transfer_revision"
        source_id = f"{transfer.pk}:{uuid4().hex}"
    else:
        source_type = "transfer"
        source_id = str(transfer.pk)

    entry = create_journal_entry(
        user=user,
        currency_code=source.currency_code,
        description=f"Transfer #{transfer.pk}",
        entry_date=transfer.transfer_date,
        source_type=source_type,
        source_id=source_id,
    )

    add_journal_line(
        entry,
        destination_ledger,
        debit_paise=transfer.amount_paise,
        description="Transfer received",
    )
    add_journal_line(
        entry,
        source_ledger,
        credit_paise=transfer.amount_paise,
        description="Transfer sent",
    )

    return post_journal_entry(entry, user)


@transaction.atomic
def reverse_transfer_ledger_entry(transfer, description=None):
    if transfer.pk is None:
        raise ValidationError("A saved transfer is required.")

    entry = _get_latest_source_entry(
        transfer.user,
        ("transfer", "transfer_revision"),
        transfer.pk,
    )

    # Backward compatibility for transfers created before ledger
    # integration was introduced.
    if entry is None:
        entry = create_transfer_ledger_entry(transfer)

    if entry.status != "posted":
        raise ValidationError(
            "The transfer's existing ledger entry is not posted."
        )

    if hasattr(entry, "reversal_entry"):
        raise ValidationError(
            "The latest transfer ledger entry is already reversed."
        )

    return reverse_journal_entry(
        entry,
        transfer.user,
        description=(
            description or f"Transfer #{transfer.pk} reversed"
        ),
    )
