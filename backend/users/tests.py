
from django.contrib.auth import get_user_model
from django.test import TestCase

from rest_framework import serializers

from ledger.models import LedgerAccount
from users.serializers import UserRegistrationSerializer


User = get_user_model()


class UserRegistrationTests(TestCase):

    def get_registration_data(self, **overrides):
        data = {
            "username": "finora_new_user",
            "email": "newuser@example.com",
            "password": "Finora@Secure12345",
            "password_confirm": "Finora@Secure12345",
            "phone_number": "9876543210",
            "preferred_currency": "INR",
            "preferred_language": "en",
        }

        data.update(overrides)
        return data

    def test_registration_creates_user(self):
        serializer = UserRegistrationSerializer(
            data=self.get_registration_data()
        )

        self.assertTrue(
            serializer.is_valid(),
            serializer.errors,
        )

        user = serializer.save()

        self.assertTrue(
            User.objects.filter(pk=user.pk).exists()
        )

        self.assertTrue(
            user.check_password("Finora@Secure12345")
        )

    def test_registration_creates_eight_default_ledger_accounts(self):
        serializer = UserRegistrationSerializer(
            data=self.get_registration_data()
        )

        self.assertTrue(
            serializer.is_valid(),
            serializer.errors,
        )

        user = serializer.save()

        accounts = LedgerAccount.objects.filter(
            user=user,
            currency_code="INR",
        )

        self.assertEqual(accounts.count(), 8)

    def test_registration_uses_preferred_currency(self):
        serializer = UserRegistrationSerializer(
            data=self.get_registration_data(
                preferred_currency="usd",
            )
        )

        self.assertTrue(
            serializer.is_valid(),
            serializer.errors,
        )

        user = serializer.save()

        self.assertEqual(user.preferred_currency, "USD")

        self.assertEqual(
            LedgerAccount.objects.filter(
                user=user,
                currency_code="USD",
            ).count(),
            8,
        )

    def test_registration_normalizes_email(self):
        serializer = UserRegistrationSerializer(
            data=self.get_registration_data(
                email="  NEWUSER@EXAMPLE.COM  ",
            )
        )

        self.assertTrue(
            serializer.is_valid(),
            serializer.errors,
        )

        user = serializer.save()

        self.assertEqual(
            user.email,
            "newuser@example.com",
        )

    def test_duplicate_email_is_rejected(self):
        User.objects.create_user(
            username="existing_user",
            email="newuser@example.com",
            password="Finora@Secure12345",
        )

        serializer = UserRegistrationSerializer(
            data=self.get_registration_data()
        )

        self.assertFalse(serializer.is_valid())
        self.assertIn("email", serializer.errors)

    def test_password_mismatch_is_rejected(self):
        serializer = UserRegistrationSerializer(
            data=self.get_registration_data(
                password_confirm="DifferentPassword123!",
            )
        )

        self.assertFalse(serializer.is_valid())
        self.assertIn("password_confirm", serializer.errors)

    def test_invalid_currency_is_rejected(self):
        serializer = UserRegistrationSerializer(
            data=self.get_registration_data(
                preferred_currency="INVALID",
            )
        )

        self.assertFalse(serializer.is_valid())
        self.assertIn(
            "preferred_currency",
            serializer.errors,
        )

    def test_failed_chart_creation_rolls_back_registration(self):
        from unittest.mock import patch

        with patch(
            "ledger.services.create_default_chart_of_accounts",
            side_effect=Exception("Chart creation failed"),
        ):
            serializer = UserRegistrationSerializer(
                data=self.get_registration_data()
            )

            self.assertTrue(
                serializer.is_valid(),
                serializer.errors,
            )

            with self.assertRaises(Exception):
                serializer.save()

        self.assertFalse(
            User.objects.filter(
                username="finora_new_user"
            ).exists()
        )
