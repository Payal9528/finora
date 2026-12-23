
from django.db import transaction as db_transaction
from django.db.models import Q

from rest_framework import generics, permissions
from rest_framework.exceptions import ValidationError

from audit.services import create_audit_log, get_model_snapshot

from .models import Transaction, Transfer
from .serializers import TransactionSerializer, TransferSerializer
from .pagination import TransactionPagination
from .idempotency import execute_idempotent_create
from .services import (
    create_transaction,
    update_transaction,
    get_account_balance_paise,
    lock_user_accounts,
    lock_transaction_record,
    lock_transfer_record,
    void_transaction,
    void_transfer,
)


def lock_accounts(*accounts, user):
    account_ids = [
        account.pk for account in accounts if account is not None
    ]
    return lock_user_accounts(account_ids, user)


def get_void_reason(request):
    data = request.data

    if data is None:
        return None

    return data.get("reason")


class TransactionListCreateView(generics.ListCreateAPIView):
    serializer_class = TransactionSerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = TransactionPagination

    def get_queryset(self):
        queryset = Transaction.objects.filter(
            user=self.request.user
        ).select_related(
            "account",
            "category",
        ).order_by(
            "-transaction_date",
            "-id",
        )

        transaction_type = self.request.query_params.get("transaction_type")

        if transaction_type:
            if transaction_type not in ["income", "expense"]:
                raise ValidationError({
                    "transaction_type": "Use income or expense."
                })
            queryset = queryset.filter(transaction_type=transaction_type)

        account_id = self.request.query_params.get("account")
        if account_id:
            queryset = queryset.filter(account_id=account_id)

        category_id = self.request.query_params.get("category")
        if category_id:
            queryset = queryset.filter(category_id=category_id)

        search = self.request.query_params.get("search")
        if search:
            queryset = queryset.filter(title__icontains=search)

        return queryset

    def create(self, request, *args, **kwargs):
        return execute_idempotent_create(
            self,
            request,
            "transaction.create",
            lambda: super(
                TransactionListCreateView,
                self,
            ).create(request, *args, **kwargs),
        )

    def perform_create(self, serializer):
        with db_transaction.atomic():
            instance = create_transaction(
                self.request.user,
                serializer.validated_data,
            )

            serializer.instance = instance

            create_audit_log(
                user=self.request.user,
                action="create",
                instance=instance,
                request=self.request,
                description="Transaction created.",
            )


class TransactionDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = TransactionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Transaction.objects.filter(
            user=self.request.user
        ).select_related(
            "account",
            "category",
        )

    def perform_update(self, serializer):
        with db_transaction.atomic():
            locked_instance = lock_transaction_record(
                serializer.instance,
                self.request.user,
            )

            before_data = get_model_snapshot(locked_instance)

            instance = update_transaction(
                locked_instance,
                self.request.user,
                serializer.validated_data,
            )

            serializer.instance = instance

            create_audit_log(
                user=self.request.user,
                action="update",
                instance=instance,
                before_data=before_data,
                request=self.request,
                description="Transaction updated.",
            )

    def perform_destroy(self, instance):
        with db_transaction.atomic():
            locked_instance = lock_transaction_record(
                instance,
                self.request.user,
            )

            before_data = get_model_snapshot(locked_instance)
            reason = get_void_reason(self.request)

            voided_instance = void_transaction(
                locked_instance,
                self.request.user,
                reason=reason,
            )

            create_audit_log(
                user=self.request.user,
                action="void",
                instance=voided_instance,
                before_data=before_data,
                request=self.request,
                reason=voided_instance.void_reason,
                description="Transaction voided. Financial history retained.",
            )


class TransferListCreateView(generics.ListCreateAPIView):
    serializer_class = TransferSerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = TransactionPagination

    def get_queryset(self):
        queryset = Transfer.objects.filter(
            user=self.request.user
        ).select_related(
            "from_account",
            "to_account",
        ).order_by(
            "-transfer_date",
            "-id",
        )

        account_id = self.request.query_params.get("account")
        if account_id:
            queryset = queryset.filter(
                Q(from_account_id=account_id)
                | Q(to_account_id=account_id)
            )

        return queryset

    def create(self, request, *args, **kwargs):
        return execute_idempotent_create(
            self,
            request,
            "transfer.create",
            lambda: super(
                TransferListCreateView,
                self,
            ).create(request, *args, **kwargs),
        )

    def perform_create(self, serializer):
        from transactions.ledger_services import (
            create_transfer_ledger_entry,
        )

        from_account = serializer.validated_data["from_account"]
        to_account = serializer.validated_data["to_account"]
        amount = serializer.validated_data["amount_paise"]

        with db_transaction.atomic():
            locked = lock_accounts(
                from_account,
                to_account,
                user=self.request.user,
            )

            source = locked[from_account.pk]
            destination = locked[to_account.pk]

            if source.pk == destination.pk:
                raise ValidationError({
                    "to_account": "Source and destination must be different."
                })

            if source.currency_code != destination.currency_code:
                raise ValidationError({
                    "to_account": (
                        "Transfers between different currencies "
                        "are not supported."
                    )
                })

            if amount <= 0:
                raise ValidationError({
                    "amount_paise": "Amount must be greater than zero."
                })

            current_balance = get_account_balance_paise(source)

            if current_balance < amount:
                raise ValidationError({
                    "amount_paise": (
                        "Insufficient balance in the source account."
                    )
                })

            instance = serializer.save(user=self.request.user)

            create_transfer_ledger_entry(instance)

            create_audit_log(
                user=self.request.user,
                action="create",
                instance=instance,
                request=self.request,
                description="Account transfer created.",
            )


class TransferDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = TransferSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Transfer.objects.filter(
            user=self.request.user
        ).select_related(
            "from_account",
            "to_account",
        )

    def perform_update(self, serializer):
        from transactions.ledger_services import (
            create_transfer_ledger_entry,
            reverse_transfer_ledger_entry,
        )

        with db_transaction.atomic():
            old_transfer = lock_transfer_record(
                serializer.instance,
                self.request.user,
            )

            if old_transfer.is_voided:
                raise ValidationError({
                    "detail": "A voided transfer cannot be updated."
                })

            before_data = get_model_snapshot(old_transfer)

            new_from = serializer.validated_data.get(
                "from_account",
                old_transfer.from_account,
            )
            new_to = serializer.validated_data.get(
                "to_account",
                old_transfer.to_account,
            )
            new_amount = serializer.validated_data.get(
                "amount_paise",
                old_transfer.amount_paise,
            )

            locked = lock_accounts(
                old_transfer.from_account,
                old_transfer.to_account,
                new_from,
                new_to,
                user=self.request.user,
            )

            old_source = locked[old_transfer.from_account_id]
            old_destination = locked[old_transfer.to_account_id]

            source = locked[new_from.pk]
            destination = locked[new_to.pk]

            if source.pk == destination.pk:
                raise ValidationError({
                    "to_account": "Source and destination must be different."
                })

            if source.currency_code != destination.currency_code:
                raise ValidationError({
                    "to_account": (
                        "Transfers between different currencies "
                        "are not supported."
                    )
                })

            if new_amount <= 0:
                raise ValidationError({
                    "amount_paise": "Amount must be greater than zero."
                })

            projected_balances = {
                account_id: get_account_balance_paise(account)
                for account_id, account in locked.items()
            }

            projected_balances[old_source.pk] += old_transfer.amount_paise
            projected_balances[old_destination.pk] -= old_transfer.amount_paise

            projected_balances[source.pk] -= new_amount
            projected_balances[destination.pk] += new_amount

            for balance in projected_balances.values():
                if balance < 0:
                    raise ValidationError({
                        "amount_paise": (
                            "Updated transfer would make an "
                            "account balance negative."
                        )
                    })

            reverse_transfer_ledger_entry(
                old_transfer,
                description=(
                    f"Reversal before updating transfer #{old_transfer.pk}"
                ),
            )

            serializer.instance = old_transfer
            instance = serializer.save(user=self.request.user)

            create_transfer_ledger_entry(
                instance,
                revision=True,
            )

            create_audit_log(
                user=self.request.user,
                action="update",
                instance=instance,
                before_data=before_data,
                request=self.request,
                description="Account transfer updated.",
            )

    def perform_destroy(self, instance):
        with db_transaction.atomic():
            locked_instance = lock_transfer_record(
                instance,
                self.request.user,
            )

            before_data = get_model_snapshot(locked_instance)
            reason = get_void_reason(self.request)

            voided_instance = void_transfer(
                locked_instance,
                self.request.user,
                reason=reason,
            )

            create_audit_log(
                user=self.request.user,
                action="void",
                instance=voided_instance,
                before_data=before_data,
                request=self.request,
                reason=voided_instance.void_reason,
                description="Transfer voided. Financial history retained.",
            )
