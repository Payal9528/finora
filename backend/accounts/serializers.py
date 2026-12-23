
from rest_framework import serializers

from .models import Account, AccountAdjustment
from transactions.services import get_account_balance_paise


class AccountSerializer(serializers.ModelSerializer):
    current_balance_paise = serializers.SerializerMethodField()

    class Meta:
        model = Account
        fields = [
            "id",
            "name",
            "account_type",
            "currency_code",
            "opening_balance_paise",
            "current_balance_paise",
            "is_active",
            "created_at",
            "updated_at",
        ]
        read_only_fields = [
            "id",
            "current_balance_paise",
            "created_at",
            "updated_at",
        ]

    def get_current_balance_paise(self, account):
        return get_account_balance_paise(account)

    def validate_name(self, value):
        value = value.strip()

        if not value:
            raise serializers.ValidationError(
                "Account name cannot be empty."
            )

        return value

    def validate_currency_code(self, value):
        value = value.strip().upper()

        if len(value) != 3 or not value.isalpha():
            raise serializers.ValidationError(
                "Currency code must contain 3 letters."
            )

        return value

    def validate_opening_balance_paise(self, value):
        if value < 0:
            raise serializers.ValidationError(
                "Opening balance cannot be negative."
            )

        if self.instance is not None:
            if value != self.instance.opening_balance_paise:
                raise serializers.ValidationError(
                    "Opening balance cannot be changed after "
                    "account creation. Use account adjustment instead."
                )

        return value

    def create(self, validated_data):
        validated_data["user"] = self.context["request"].user
        return super().create(validated_data)


class AccountAdjustmentSerializer(serializers.ModelSerializer):
    class Meta:
        model = AccountAdjustment
        fields = [
            "id",
            "amount_paise",
            "reason",
            "adjustment_date",
            "created_at",
        ]

        read_only_fields = [
            "id",
            "created_at",
        ]

        extra_kwargs = {
            "adjustment_date": {
                "required": False,
            },
        }

    def validate_amount_paise(self, value):
        if value == 0:
            raise serializers.ValidationError(
                "Adjustment amount cannot be zero."
            )

        return value

    def validate_reason(self, value):
        value = value.strip()

        if not value:
            raise serializers.ValidationError(
                "Adjustment reason cannot be empty."
            )

        return value
