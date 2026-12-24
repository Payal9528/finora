
from django.db import transaction as db_transaction
from django.db.models import Q, Sum
from django.utils import timezone

from rest_framework import serializers

from accounts.models import Account, AccountAdjustment
from transactions.models import Transaction, Transfer


def get_account_balance_paise(account):
    """Calculate current operational account balance."""

    transaction_totals = Transaction.objects.filter(
        user_id=account.user_id,
        account=account,
        is_voided=False,
    ).aggregate(
        income=Sum("amount_paise", filter=Q(transaction_type="income")),
        expenses=Sum("amount_paise", filter=Q(transaction_type="expense")),
    )

    transfer_totals = Transfer.objects.filter(
        user_id=account.user_id,
        is_voided=False,
    ).aggregate(
        incoming=Sum(
            "amount_paise",
            filter=Q(
                to_account=account,
                from_account__currency_code=account.currency_code,
            ),
        ),
        outgoing=Sum(
            "amount_paise",
            filter=Q(
                from_account=account,
                to_account__currency_code=account.currency_code,
            ),
        ),
    )

    adjustment_total = AccountAdjustment.objects.filter(
        account=account,
    ).aggregate(total=Sum("amount_paise"))["total"] or 0

    return (
        account.opening_balance_paise
        + (transaction_totals["income"] or 0)
        - (transaction_totals["expenses"] or 0)
        + (transfer_totals["incoming"] or 0)
        - (transfer_totals["outgoing"] or 0)
        + adjustment_total
    )


def lock_user_accounts(account_ids, user):
    account_ids = sorted(set(account_ids))

    accounts = list(
        Account.objects.select_for_update()
        .filter(
            pk__in=account_ids,
            user=user,
            is_active=True,
        )
        .order_by("pk")
    )

    accounts_by_id = {
        account.pk: account for account in accounts
    }

    if len(accounts_by_id) != len(account_ids):
        raise serializers.ValidationError({
            "account": "One or more accounts were not found or are inactive."
        })

    for account in accounts:
        if account.account_type == "credit_card":
            raise serializers.ValidationError({
                "account": "Credit card accounting is not enabled yet."
            })

    return accounts_by_id


def lock_transaction_record(instance, user):
    try:
        return Transaction.objects.select_for_update().get(
            pk=instance.pk,
            user=user,
        )
    except Transaction.DoesNotExist:
        raise serializers.ValidationError({
            "detail": "Transaction not found."
        })


def lock_transfer_record(instance, user):
    try:
        return Transfer.objects.select_for_update().get(
            pk=instance.pk,
            user=user,
        )
    except Transfer.DoesNotExist:
        raise serializers.ValidationError({
            "detail": "Transfer not found."
        })


def normalize_void_reason(reason):
    if reason is None:
        reason = ""

    if not isinstance(reason, str):
        raise serializers.ValidationError({
            "reason": "Void reason must be text."
        })

    reason = reason.strip()

    if not reason:
        reason = "Voided by user"

    if len(reason) > 255:
        raise serializers.ValidationError({
            "reason": "Void reason cannot exceed 255 characters."
        })

    return reason


def validate_positive_amount(amount):
    if isinstance(amount, bool) or not isinstance(amount, int) or amount <= 0:
        raise serializers.ValidationError({
            "amount_paise": "Amount must be a positive integer."
        })


def validate_non_negative_balance(account, projected_balance):
    if projected_balance < 0:
        available = get_account_balance_paise(account)

        raise serializers.ValidationError({
            "amount_paise": (
                "Insufficient account balance. "
                f"Current balance: {available} paise."
            )
        })


def create_transaction(user, validated_data):
    with db_transaction.atomic():
        requested_account = validated_data["account"]

        account = lock_user_accounts(
            [requested_account.pk],
            user,
        )[requested_account.pk]

        amount = validated_data["amount_paise"]
        transaction_type = validated_data["transaction_type"]

        validate_positive_amount(amount)

        if transaction_type not in ("income", "expense"):
            raise serializers.ValidationError({
                "transaction_type": "Only income and expense are supported."
            })

        current_balance = get_account_balance_paise(account)

        if transaction_type == "expense":
            validate_non_negative_balance(
                account,
                current_balance - amount,
            )

        instance = Transaction.objects.create(
            user=user,
            **{
                **validated_data,
                "account": account,
            },
        )

        from transactions.ledger_services import (
            create_transaction_ledger_entry,
        )

        create_transaction_ledger_entry(instance)

        return instance


def update_transaction(instance, user, validated_data):
    with db_transaction.atomic():
        instance = lock_transaction_record(instance, user)

        if instance.bill_payments.exists():
            raise serializers.ValidationError({
                "detail": (
                    "This transaction is linked to a bill payment and cannot "
                    "be updated directly. Manage it through the bill payment workflow."
                )
            })

        if instance.is_voided:
            raise serializers.ValidationError({
                "detail": "A voided transaction cannot be updated."
            })

        old_account_id = instance.account_id
        requested_account = validated_data.get("account", instance.account)
        new_account_id = requested_account.pk

        locked = lock_user_accounts(
            [old_account_id, new_account_id],
            user,
        )

        old_account = locked[old_account_id]
        new_account = locked[new_account_id]

        old_type = instance.transaction_type
        old_amount = instance.amount_paise

        new_type = validated_data.get("transaction_type", old_type)
        new_amount = validated_data.get("amount_paise", old_amount)

        validate_positive_amount(new_amount)

        if new_type not in ("income", "expense"):
            raise serializers.ValidationError({
                "transaction_type": "Only income and expense are supported."
            })

        old_balance = get_account_balance_paise(old_account)

        if old_type == "income":
            old_balance -= old_amount
        else:
            old_balance += old_amount

        if old_account_id != new_account_id:
            validate_non_negative_balance(old_account, old_balance)
            new_balance = get_account_balance_paise(new_account)
        else:
            new_balance = old_balance

        if new_type == "income":
            new_balance += new_amount
        else:
            new_balance -= new_amount

        validate_non_negative_balance(new_account, new_balance)

        from transactions.ledger_services import (
            reverse_transaction_ledger_entry,
            create_transaction_ledger_entry,
        )

        reverse_transaction_ledger_entry(
            instance,
            description=f"Reversal before updating transaction #{instance.pk}",
        )

        for field, value in validated_data.items():
            setattr(instance, field, value)

        instance.user = user
        instance.save()

        create_transaction_ledger_entry(
            instance,
            revision=True,
        )

        return instance


def void_transaction(instance, user, reason=None):
    with db_transaction.atomic():
        instance = lock_transaction_record(instance, user)

        if instance.bill_payments.exists():
            raise serializers.ValidationError({
                "detail": (
                    "This transaction is linked to a bill payment and cannot "
                    "be voided directly. Manage it through the bill payment workflow."
                )
            })

        if instance.is_voided:
            raise serializers.ValidationError({
                "detail": "Transaction is already voided."
            })

        account = (
            Account.objects.select_for_update()
            .filter(
                pk=instance.account_id,
                user=user,
                is_active=True,
            )
            .first()
        )

        if account is None:
            raise serializers.ValidationError({
                "account": "Account not found or inactive."
            })

        if account.account_type == "credit_card":
            raise serializers.ValidationError({
                "account": "Credit card accounting is not enabled yet."
            })

        if instance.transaction_type not in ("income", "expense"):
            raise serializers.ValidationError({
                "detail": "Only income and expense transactions can be voided."
            })

        current_balance = get_account_balance_paise(account)

        if instance.transaction_type == "income":
            projected_balance = current_balance - instance.amount_paise
        else:
            projected_balance = current_balance + instance.amount_paise

        if projected_balance < 0:
            raise serializers.ValidationError({
                "detail": (
                    "Transaction cannot be voided because "
                    "the account balance would become negative."
                )
            })

        from transactions.ledger_services import (
            reverse_transaction_ledger_entry,
        )

        reverse_transaction_ledger_entry(
            instance,
            description=f"Void transaction #{instance.pk}",
        )

        instance.is_voided = True
        instance.voided_at = timezone.now()
        instance.void_reason = normalize_void_reason(reason)

        instance.save(update_fields=[
            "is_voided",
            "voided_at",
            "void_reason",
            "updated_at",
        ])

        return instance


def void_transfer(instance, user, reason=None):
    with db_transaction.atomic():
        instance = lock_transfer_record(instance, user)

        if instance.is_voided:
            raise serializers.ValidationError({
                "detail": "Transfer is already voided."
            })

        source_account_id = instance.from_account_id
        destination_account_id = instance.to_account_id

        accounts = list(
            Account.objects.select_for_update()
            .filter(
                pk__in=[source_account_id, destination_account_id],
                user=user,
                is_active=True,
            )
            .order_by("pk")
        )

        account_map = {
            account.pk: account for account in accounts
        }

        if len(account_map) != 2:
            raise serializers.ValidationError({
                "account": "Transfer accounts were not found or are inactive."
            })

        source = account_map[source_account_id]
        destination = account_map[destination_account_id]

        if (
            source.account_type == "credit_card"
            or destination.account_type == "credit_card"
        ):
            raise serializers.ValidationError({
                "account": "Credit card accounting is not enabled yet."
            })

        if source.currency_code != destination.currency_code:
            raise serializers.ValidationError({
                "account": "Transfer accounts must use the same currency."
            })

        source_balance = get_account_balance_paise(source)
        destination_balance = get_account_balance_paise(destination)

        projected_source = source_balance + instance.amount_paise
        projected_destination = destination_balance - instance.amount_paise

        if projected_destination < 0 or projected_source < 0:
            raise serializers.ValidationError({
                "detail": "Transfer cannot be reversed safely."
            })

        from transactions.ledger_services import (
            reverse_transfer_ledger_entry,
        )

        reverse_transfer_ledger_entry(
            instance,
            description=f"Void transfer #{instance.pk}",
        )

        instance.is_voided = True
        instance.voided_at = timezone.now()
        instance.void_reason = normalize_void_reason(reason)

        instance.save(update_fields=[
            "is_voided",
            "voided_at",
            "void_reason",
            "updated_at",
        ])

        return instance
