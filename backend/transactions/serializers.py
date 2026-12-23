
from django.db.models import Q
from rest_framework import serializers

from .models import Transaction, Category, Transfer
from accounts.models import Account


class TransactionSerializer(serializers.ModelSerializer):
    user = serializers.PrimaryKeyRelatedField(read_only=True)

    account = serializers.PrimaryKeyRelatedField(
        queryset=Account.objects.none()
    )

    category = serializers.PrimaryKeyRelatedField(
        queryset=Category.objects.none(),
        required=False,
        allow_null=True,
    )

    class Meta:
        model = Transaction
        fields = [
            "id",
            "user",
            "account",
            "category",
            "transaction_type",
            "amount_paise",
            "title",
            "note",
            "transaction_date",
            "payment_method",
            "is_voided",
            "voided_at",
            "void_reason",
            "created_at",
            "updated_at",
        ]
        read_only_fields = [
            "id",
            "user",
            "is_voided",
            "voided_at",
            "void_reason",
            "created_at",
            "updated_at",
        ]

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)

        request = self.context.get("request")

        if request and request.user.is_authenticated:
            self.fields["account"].queryset = Account.objects.filter(
                user=request.user,
                is_active=True,
            )

            self.fields["category"].queryset = Category.objects.filter(
                Q(user=request.user) | Q(user__isnull=True)
            )

    def validate_amount_paise(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Transaction amount must be greater than zero."
            )
        return value

    def validate_title(self, value):
        value = value.strip()

        if not value:
            raise serializers.ValidationError(
                "Transaction title cannot be empty."
            )

        return value

    def validate(self, attrs):
        transaction_type = attrs.get(
            "transaction_type",
            getattr(self.instance, "transaction_type", None),
        )

        category = attrs.get(
            "category",
            getattr(self.instance, "category", None),
        )

        if transaction_type == "transfer":
            raise serializers.ValidationError({
                "transaction_type": (
                    "Use the dedicated Transfer API for account transfers."
                )
            })

        if category and transaction_type:
            if category.category_type != transaction_type:
                raise serializers.ValidationError({
                    "category": "Category type must match transaction type."
                })

        return attrs


class TransferSerializer(serializers.ModelSerializer):
    user = serializers.PrimaryKeyRelatedField(read_only=True)

    from_account = serializers.PrimaryKeyRelatedField(
        queryset=Account.objects.none()
    )

    to_account = serializers.PrimaryKeyRelatedField(
        queryset=Account.objects.none()
    )

    class Meta:
        model = Transfer
        fields = [
            "id",
            "user",
            "from_account",
            "to_account",
            "amount_paise",
            "transfer_date",
            "note",
            "reference_number",
            "is_voided",
            "voided_at",
            "void_reason",
            "created_at",
            "updated_at",
        ]
        read_only_fields = [
            "id",
            "user",
            "is_voided",
            "voided_at",
            "void_reason",
            "created_at",
            "updated_at",
        ]

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)

        request = self.context.get("request")

        if request and request.user.is_authenticated:
            active_accounts = Account.objects.filter(
                user=request.user,
                is_active=True,
            )

            self.fields["from_account"].queryset = active_accounts
            self.fields["to_account"].queryset = active_accounts

    def validate_amount_paise(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Transfer amount must be greater than zero."
            )
        return value

    def validate(self, attrs):
        from_account = attrs.get(
            "from_account",
            getattr(self.instance, "from_account", None),
        )

        to_account = attrs.get(
            "to_account",
            getattr(self.instance, "to_account", None),
        )

        if from_account and to_account:
            if from_account.id == to_account.id:
                raise serializers.ValidationError({
                    "to_account": (
                        "You cannot transfer money to the same account."
                    )
                })

            if from_account.currency_code != to_account.currency_code:
                raise serializers.ValidationError({
                    "to_account": (
                        "Transfers between different currencies "
                        "are not supported yet."
                    )
                })

        return attrs

    def create(self, validated_data):
        validated_data["user"] = self.context["request"].user
        return super().create(validated_data)
