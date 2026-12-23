
from django.db import transaction as db_transaction
from transactions.services import get_account_balance_paise
from django.utils import timezone

from rest_framework import serializers

from accounts.models import Account, AccountAdjustment
from ledger.models import LedgerAccount, JournalEntry
from ledger.services import (
    create_default_chart_of_accounts,
    create_journal_entry,
    add_journal_line,
    post_journal_entry,
)
from transactions.services import get_account_balance_paise


def create_account_ledger_mapping(user, account):
    """
    Create or retrieve the ledger account linked to an operational account.
    Create the opening-balance journal exactly once.
    """

    if account.pk is None or account.user_id != user.id:
        raise serializers.ValidationError({
            "account": "Invalid account ownership."
        })

    if account.account_type == "credit_card":
        ledger_account_type = "liability"
    else:
        ledger_account_type = "asset"

    create_default_chart_of_accounts(
        user,
        currency_code=account.currency_code,
    )

    ledger_account, created = LedgerAccount.objects.get_or_create(
        account=account,
        defaults={
            "user": user,
            "code": f"A{account.pk}",
            "name": account.name,
            "account_type": ledger_account_type,
            "currency_code": account.currency_code,
            "is_system": False,
            "is_active": True,
        },
    )

    if not created:
        if (
            ledger_account.user_id != user.id
            or ledger_account.currency_code != account.currency_code
            or ledger_account.account_type != ledger_account_type
        ):
            raise serializers.ValidationError({
                "account": "Existing ledger mapping does not match account."
            })

        if not ledger_account.is_active:
            raise serializers.ValidationError({
                "account": "Linked ledger account is inactive."
            })

        if ledger_account.name != account.name:
            ledger_account.name = account.name
            ledger_account.save(update_fields=["name"])

    if account.opening_balance_paise > 0:
        source_type = "account_opening"
        source_id = str(account.pk)

        existing_entry = JournalEntry.objects.filter(
            user=user,
            source_type=source_type,
            source_id=source_id,
        ).first()

        if existing_entry:
            if existing_entry.status != "posted":
                raise serializers.ValidationError({
                    "opening_balance": (
                        "An opening balance journal exists but is not posted."
                    )
                })
        else:
            chart = create_default_chart_of_accounts(
                user,
                currency_code=account.currency_code,
            )

            entry = create_journal_entry(
                user=user,
                currency_code=account.currency_code,
                description=f"Opening balance - {account.name}",
                entry_date=account.created_at or timezone.now(),
                source_type=source_type,
                source_id=source_id,
            )

            if ledger_account_type == "asset":
                add_journal_line(
                    entry,
                    ledger_account,
                    debit_paise=account.opening_balance_paise,
                    description="Opening account balance",
                )
                add_journal_line(
                    entry,
                    chart["3001"],
                    credit_paise=account.opening_balance_paise,
                    description="Opening balance equity",
                )
            else:
                add_journal_line(
                    entry,
                    chart["3001"],
                    debit_paise=account.opening_balance_paise,
                    description="Opening balance equity",
                )
                add_journal_line(
                    entry,
                    ledger_account,
                    credit_paise=account.opening_balance_paise,
                    description="Opening liability balance",
                )

            post_journal_entry(entry, user)

    return ledger_account


def create_adjustment_journal_entry(adjustment):
    """
    Create a balanced ledger journal for an account adjustment.
    Safe to call repeatedly for the same adjustment.
    """

    account = adjustment.account
    user = account.user

    if account.account_type == "credit_card":
        raise serializers.ValidationError({
            "account": "Credit card adjustments are not enabled yet."
        })

    source_type = "account_adjustment"
    source_id = str(adjustment.pk)

    existing_entry = JournalEntry.objects.filter(
        user=user,
        source_type=source_type,
        source_id=source_id,
    ).first()

    if existing_entry:
        if existing_entry.status != "posted":
            raise serializers.ValidationError({
                "adjustment": "Existing adjustment journal is not posted."
            })
        return existing_entry

    ledger_account = create_account_ledger_mapping(
        user=user,
        account=account,
    )

    chart = create_default_chart_of_accounts(
        user,
        currency_code=account.currency_code,
    )

    amount = abs(adjustment.amount_paise)

    entry = create_journal_entry(
        user=user,
        currency_code=account.currency_code,
        description=f"Balance adjustment - {adjustment.reason}",
        entry_date=adjustment.adjustment_date,
        source_type=source_type,
        source_id=source_id,
    )

    if adjustment.amount_paise > 0:
        add_journal_line(
            entry,
            ledger_account,
            debit_paise=amount,
            description="Account balance increase",
        )
        add_journal_line(
            entry,
            chart["3002"],
            credit_paise=amount,
            description="Balance adjustment equity",
        )
    else:
        add_journal_line(
            entry,
            chart["3002"],
            debit_paise=amount,
            description="Balance adjustment equity",
        )
        add_journal_line(
            entry,
            ledger_account,
            credit_paise=amount,
            description="Account balance decrease",
        )

    return post_journal_entry(entry, user)


@db_transaction.atomic
def create_account_adjustment(user, account_id, validated_data):
    """
    Create a balance correction and its ledger journal atomically.

    Positive amount increases balance.
    Negative amount decreases balance.
    """

    amount = validated_data["amount_paise"]

    if amount == 0:
        raise serializers.ValidationError({
            "amount_paise": "Adjustment amount cannot be zero."
        })

    try:
        account = (
            Account.objects.select_for_update()
            .get(
                pk=account_id,
                user=user,
                is_active=True,
            )
        )
    except Account.DoesNotExist:
        raise serializers.ValidationError({
            "account": "Account not found or inactive."
        })

    if account.account_type == "credit_card":
        raise serializers.ValidationError({
            "account": (
                "Credit card adjustments are not enabled yet."
            )
        })

    current_balance = get_account_balance_paise(account)
    projected_balance = current_balance + amount

    if projected_balance < 0:
        raise serializers.ValidationError({
            "amount_paise": (
                "Adjustment cannot make the account balance negative. "
                f"Current balance: {current_balance} paise."
            )
        })

    adjustment_date = validated_data.get(
        "adjustment_date",
        timezone.now(),
    )

    adjustment = AccountAdjustment.objects.create(
        account=account,
        amount_paise=amount,
        reason=validated_data["reason"],
        adjustment_date=adjustment_date,
    )

    create_adjustment_journal_entry(adjustment)

    return adjustment
