
from datetime import datetime, time

from django.db import transaction as db_transaction
from django.db.models import Q, Sum
from django.utils import timezone

from rest_framework import generics, permissions
from rest_framework.exceptions import ValidationError, NotFound
from rest_framework.response import Response

from audit.services import create_audit_log, get_model_snapshot

from .models import Bill, BillPayment
from .serializers import BillSerializer, BillPaymentSerializer

from transactions.services import create_transaction
from transactions.idempotency import execute_idempotent_create


def get_bill_paid_amount(bill):
    return bill.payments.filter(
        Q(transaction__isnull=True)
        | Q(transaction__is_voided=False)
    ).aggregate(
        total=Sum("amount_paise")
    )["total"] or 0


class BillListCreateView(generics.ListCreateAPIView):
    serializer_class = BillSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = Bill.objects.filter(
            user=self.request.user
        ).order_by("due_date", "id")

        bill_type = self.request.query_params.get("bill_type")
        if bill_type:
            queryset = queryset.filter(bill_type=bill_type)

        frequency = self.request.query_params.get("repeat_frequency")
        if frequency:
            queryset = queryset.filter(repeat_frequency=frequency)

        return queryset

    def perform_create(self, serializer):
        with db_transaction.atomic():
            instance = serializer.save(user=self.request.user)

            create_audit_log(
                user=self.request.user,
                action="create",
                instance=instance,
                request=self.request,
                description="Bill created.",
            )


class BillDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = BillSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Bill.objects.filter(
            user=self.request.user
        )

    def perform_update(self, serializer):
        with db_transaction.atomic():
            bill = Bill.objects.select_for_update().get(
                pk=serializer.instance.pk,
                user=self.request.user,
            )

            before_data = get_model_snapshot(bill)

            new_amount = serializer.validated_data.get(
                "amount_paise",
                bill.amount_paise,
            )

            paid_amount = get_bill_paid_amount(bill)

            if new_amount < paid_amount:
                raise ValidationError({
                    "amount_paise": (
                        "Bill amount cannot be less than "
                        "the amount already paid."
                    )
                })

            serializer.instance = bill
            instance = serializer.save(user=self.request.user)

            create_audit_log(
                user=self.request.user,
                action="update",
                instance=instance,
                before_data=before_data,
                request=self.request,
                description="Bill updated.",
            )

    def perform_destroy(self, instance):
        with db_transaction.atomic():
            bill = Bill.objects.select_for_update().get(
                pk=instance.pk,
                user=self.request.user,
            )

            if bill.payments.exists():
                raise ValidationError({
                    "detail": (
                        "A bill with payment history cannot be deleted."
                    )
                })

            create_audit_log(
                user=self.request.user,
                action="delete",
                instance=bill,
                request=self.request,
                description="Unpaid bill deleted.",
            )

            bill.delete()


class BillPaymentListCreateView(generics.ListCreateAPIView):
    serializer_class = BillPaymentSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_bill(self):
        try:
            return Bill.objects.get(
                pk=self.kwargs["bill_id"],
                user=self.request.user,
            )
        except Bill.DoesNotExist:
            raise NotFound("Bill not found.")

    def get_queryset(self):
        return BillPayment.objects.filter(
            bill__user=self.request.user,
            bill_id=self.kwargs["bill_id"],
        ).select_related(
            "bill",
            "transaction",
        ).order_by("-paid_date", "-id")

    def get_serializer_context(self):
        context = super().get_serializer_context()
        context["bill"] = self.get_bill()
        return context

    def create(self, request, *args, **kwargs):
        bill_id = self.kwargs["bill_id"]

        return execute_idempotent_create(
            self,
            request,
            f"bill_payment.create.{bill_id}",
            lambda: self._create_payment(request),
        )

    def _create_payment(self, request):
        bill = self.get_bill()

        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        with db_transaction.atomic():
            locked_bill = Bill.objects.select_for_update().get(
                pk=bill.pk,
                user=request.user,
            )

            amount = serializer.validated_data["amount_paise"]
            paid_amount = get_bill_paid_amount(locked_bill)
            remaining = locked_bill.amount_paise - paid_amount

            if amount > remaining:
                raise ValidationError({
                    "amount_paise": (
                        f"Payment exceeds remaining amount "
                        f"of {remaining} paise."
                    )
                })

            account = serializer.validated_data["account"]
            paid_date = serializer.validated_data["paid_date"]
            note = serializer.validated_data.get("note", "")

            transaction_date = timezone.make_aware(
                datetime.combine(paid_date, time.min)
            )

            expense = create_transaction(
                request.user,
                {
                    "account": account,
                    "category": None,
                    "transaction_type": "expense",
                    "amount_paise": amount,
                    "title": f"Bill payment: {locked_bill.title}",
                    "note": note,
                    "transaction_date": transaction_date,
                    "payment_method": "Bill payment",
                },
            )

            payment = BillPayment.objects.create(
                bill=locked_bill,
                amount_paise=amount,
                paid_date=paid_date,
                note=note,
                transaction=expense,
            )

            create_audit_log(
                user=request.user,
                action="create",
                instance=expense,
                request=request,
                description="Expense transaction created for bill payment.",
            )

            create_audit_log(
                user=request.user,
                action="create",
                instance=payment,
                request=request,
                description="Bill payment recorded.",
            )

        output = self.get_serializer(payment)
        headers = self.get_success_headers(output.data)

        return Response(
            output.data,
            status=201,
            headers=headers,
        )
