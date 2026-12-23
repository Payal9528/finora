
from typing import cast

from django.db import transaction as db_transaction
from django.db.models import QuerySet
from django.shortcuts import get_object_or_404

from rest_framework import generics, permissions, status
from rest_framework.exceptions import MethodNotAllowed, ValidationError
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from audit.services import create_audit_log, get_model_snapshot

from .models import Account, AccountAdjustment
from .serializers import (
    AccountSerializer,
    AccountAdjustmentSerializer,
)
from .services import (
    create_account_adjustment,
    create_account_ledger_mapping,
)


class AccountArchiveView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk):
        with db_transaction.atomic():
            account = get_object_or_404(
                Account.objects.select_for_update(),
                pk=pk,
                user=request.user,
            )

            if not account.is_active:
                return Response(
                    {"detail": "Account is already archived."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            before_data = get_model_snapshot(account)

            account.is_active = False
            account.save(update_fields=["is_active", "updated_at"])

            create_audit_log(
                user=request.user,
                action="update",
                instance=account,
                before_data=before_data,
                request=request,
                description="Account archived.",
            )

        return Response({
            "detail": "Account archived successfully.",
            "account_id": account.pk,
            "is_active": account.is_active,
        })


class AccountRestoreView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk):
        with db_transaction.atomic():
            account = get_object_or_404(
                Account.objects.select_for_update(),
                pk=pk,
                user=request.user,
            )

            if account.is_active:
                return Response(
                    {"detail": "Account is already active."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            before_data = get_model_snapshot(account)

            account.is_active = True
            account.save(update_fields=["is_active", "updated_at"])

            create_audit_log(
                user=request.user,
                action="update",
                instance=account,
                before_data=before_data,
                request=request,
                description="Account restored.",
            )

        return Response({
            "detail": "Account restored successfully.",
            "account_id": account.pk,
            "is_active": account.is_active,
        })


class AccountListCreateView(generics.ListCreateAPIView):
    serializer_class = AccountSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):  # pyright: ignore[reportIncompatibleMethodOverride]
        request = cast(Request, self.request)

        queryset = cast(
            QuerySet[Account],
            Account.objects.filter(
                user=request.user,
            ).order_by("-created_at"),
        )

        account_status = request.query_params.get(
            "status",
            "active",
        )

        if account_status == "active":
            return queryset.filter(is_active=True)

        if account_status == "archived":
            return queryset.filter(is_active=False)

        if account_status == "all":
            return queryset

        raise ValidationError({
            "status": "Use active, archived or all."
        })

    def perform_create(self, serializer):
        with db_transaction.atomic():
            account = serializer.save(user=self.request.user)

            # Create ledger mapping and opening balance journal.
            create_account_ledger_mapping(
                user=self.request.user,
                account=account,
            )

            create_audit_log(
                user=self.request.user,
                action="create",
                instance=account,
                request=self.request,
                description="Account created.",
            )


class AccountDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = AccountSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):  # pyright: ignore[reportIncompatibleMethodOverride]
        return cast(
            QuerySet[Account],
            Account.objects.filter(user=self.request.user),
        )

    def perform_update(self, serializer):
        with db_transaction.atomic():
            before_data = get_model_snapshot(serializer.instance)

            account = serializer.save()

            # Ensure mapping exists and remains consistent.
            # Existing mappings cannot silently change currency or type.
            create_account_ledger_mapping(
                user=self.request.user,
                account=account,
            )

            create_audit_log(
                user=self.request.user,
                action="update",
                instance=account,
                before_data=before_data,
                request=self.request,
                description="Account details updated.",
            )

    def perform_destroy(self, instance):
        # Financial accounts must be archived, never hard-deleted.
        raise MethodNotAllowed(
            "DELETE",
            detail=(
                "Accounts cannot be permanently deleted. "
                "Archive the account instead."
            ),
        )


class AccountAdjustmentListCreateView(generics.ListCreateAPIView):
    serializer_class = AccountAdjustmentSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_account(self):
        return get_object_or_404(
            Account,
            pk=self.kwargs["pk"],
            user=self.request.user,
        )

    def get_queryset(self):  # pyright: ignore[reportIncompatibleMethodOverride]
        account = self.get_account()

        return cast(
            QuerySet[AccountAdjustment],
            AccountAdjustment.objects.filter(
                account=account,
            ).order_by("-adjustment_date", "-id"),
        )

    def perform_create(self, serializer):
        with db_transaction.atomic():
            adjustment = create_account_adjustment(
                user=self.request.user,
                account_id=self.kwargs["pk"],
                validated_data=serializer.validated_data,
            )

            serializer.instance = adjustment

            create_audit_log(
                user=self.request.user,
                action="create",
                instance=adjustment,
                request=self.request,
                reason=adjustment.reason,
                description="Account balance adjustment created.",
            )
