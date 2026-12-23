
from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import transaction

from rest_framework import serializers


User = get_user_model()


class UserRegistrationSerializer(serializers.ModelSerializer):

    password = serializers.CharField(
        write_only=True,
        required=True,
        validators=[validate_password],
        style={"input_type": "password"},
    )

    password_confirm = serializers.CharField(
        write_only=True,
        required=True,
        style={"input_type": "password"},
    )

    class Meta:
        model = User
        fields = [
            "id",
            "username",
            "email",
            "password",
            "password_confirm",
            "phone_number",
            "preferred_currency",
            "preferred_language",
        ]
        read_only_fields = ["id"]

    def validate_email(self, value):
        value = value.strip().lower()

        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError(
                "This email is already registered."
            )

        return value

    def validate_preferred_currency(self, value):
        value = value.strip().upper()

        if len(value) != 3 or not value.isalpha():
            raise serializers.ValidationError(
                "Currency code must contain exactly 3 letters."
            )

        return value

    def validate(self, attrs):
        if attrs["password"] != attrs["password_confirm"]:
            raise serializers.ValidationError({
                "password_confirm": "Passwords do not match."
            })

        return attrs

    def create(self, validated_data):
        validated_data.pop("password_confirm")
        password = validated_data.pop("password")

        try:
            with transaction.atomic():

                user = User.objects.create_user(
                    password=password,
                    **validated_data,
                )

                # Create the user's default accounting structure.
                from ledger.services import (
                    create_default_chart_of_accounts,
                )

                create_default_chart_of_accounts(
                    user=user,
                    currency_code=user.preferred_currency,
                )

        except DjangoValidationError as exc:
            raise serializers.ValidationError({
                "chart_of_accounts": exc.messages,
            })

        return user


class UserProfileSerializer(serializers.ModelSerializer):

    class Meta:
        model = User
        fields = [
            "id",
            "username",
            "email",
            "phone_number",
            "preferred_currency",
            "preferred_language",
            "date_joined",
        ]

        read_only_fields = [
            "id",
            "username",
            "email",
            "date_joined",
        ]

    def validate_preferred_currency(self, value):
        value = value.strip().upper()

        if len(value) != 3 or not value.isalpha():
            raise serializers.ValidationError(
                "Currency code must contain exactly 3 letters."
            )

        return value

    def validate_preferred_language(self, value):
        value = value.strip().lower()

        if not value:
            raise serializers.ValidationError(
                "Language cannot be empty."
            )

        return value


class ForgotPasswordSerializer(serializers.Serializer):

    email = serializers.EmailField()

    def validate_email(self, value):
        return value.strip().lower()
