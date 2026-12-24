
from django.db.models import Q, Sum
from django.utils import timezone

from rest_framework import serializers

from accounts.models import Account
from .models import Bill, BillPayment


class BillSerializer(serializers.ModelSerializer):
    user = serializers.PrimaryKeyRelatedField(read_only=True)
    status = serializers.SerializerMethodField()

    class Meta:
        model = Bill
        fields = [
            "id",
            "user",
            "title",
            "bill_type",
            "amount_paise",
            "due_date",
            "repeat_frequency",
            "status",
            "reminder_enabled",
            "notes",
            "created_at",
            "updated_at",
        ]
        read_only_fields = [
            "id",
            "user",
            "status",
            "created_at",
            "updated_at",
        ]

    def validate_title(self, value):
        value = value.strip()

        if not value:
            raise serializers.ValidationError(
                "Bill title cannot be empty."
            )

        return value

    def validate_amount_paise(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Bill amount must be greater than zero."
            )

        return value

    def get_status(self, obj):
        paid_amount = obj.payments.filter(
            Q(transaction__isnull=True)
            | Q(transaction__is_voided=False)
        ).aggregate(
            total=Sum("amount_paise")
        )["total"] or 0

        if paid_amount >= obj.amount_paise:
            return "paid"

        if obj.due_date < timezone.localdate():
            return "overdue"

        return "pending"


class BillPaymentSerializer(serializers.ModelSerializer):
    transaction = serializers.PrimaryKeyRelatedField(
        read_only=True
    )

    account = serializers.PrimaryKeyRelatedField(
        queryset=Account.objects.none(),
        write_only=True,
    )

    class Meta:
        model = BillPayment
        fields = [
            "id",
            "bill",
            "account",
            "amount_paise",
            "paid_date",
            "note",
            "transaction",
            "created_at",
        ]
        read_only_fields = [
            "id",
            "bill",
            "transaction",
            "created_at",
        ]

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)

        request = self.context.get("request")

        if request and request.user.is_authenticated:
            self.fields["account"].queryset = Account.objects.filter(
                user=request.user,
                is_active=True,
            )

    def validate_amount_paise(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Payment amount must be greater than zero."
            )

        return value

    def validate(self, attrs):
        bill = self.context.get("bill")

        if bill is None:
            raise serializers.ValidationError({
                "bill": "Bill context is required."
            })

        account = attrs["account"]

        if account.user_id != bill.user_id:
            raise serializers.ValidationError({
                "account": "Account does not belong to this user."
            })

        paid_amount = bill.payments.filter(
            Q(transaction__isnull=True)
            | Q(transaction__is_voided=False)
        ).aggregate(
            total=Sum("amount_paise")
        )["total"] or 0

        remaining_amount = bill.amount_paise - paid_amount

        if remaining_amount <= 0:
            raise serializers.ValidationError({
                "bill": "This bill has already been fully paid."
            })

        if attrs["amount_paise"] > remaining_amount:
            raise serializers.ValidationError({
                "amount_paise": (
                    f"Payment exceeds remaining amount "
                    f"of {remaining_amount} paise."
                )
            })

        return attrs
