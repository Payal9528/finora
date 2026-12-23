
from django.core.exceptions import ValidationError as DjangoValidationError
from django.test import SimpleTestCase

from rest_framework import status
from rest_framework.exceptions import (
    AuthenticationFailed,
    NotAuthenticated,
    NotFound,
    PermissionDenied,
    Throttled,
    ValidationError,
)
from rest_framework.test import APIRequestFactory

from config.exceptions import custom_exception_handler


class CustomExceptionHandlerTests(SimpleTestCase):

    def setUp(self):
        self.factory = APIRequestFactory()
        self.request = self.factory.post("/api/test/")

        self.context = {
            "request": self.request,
            "view": None,
        }

    def handle_exception(self, exception):
        return custom_exception_handler(
            exception,
            self.context,
        )

    def test_validation_error_returns_friendly_message(self):
        response = self.handle_exception(
            ValidationError({
                "amount": ["Amount must be greater than zero."]
            })
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["success"], False)
        self.assertEqual(
            response.data["message"],
            "Please check your input and try again.",
        )
        self.assertEqual(
            response.data["error_type"],
            "validation_error",
        )

    def test_django_validation_error_is_handled(self):
        response = self.handle_exception(
            DjangoValidationError("Invalid amount.")
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["success"], False)
        self.assertEqual(
            response.data["error_type"],
            "validation_error",
        )

    def test_authentication_error_returns_login_message(self):
        for exception in (
            NotAuthenticated(),
            AuthenticationFailed(),
        ):
            with self.subTest(exception=type(exception).__name__):
                response = self.handle_exception(exception)

                self.assertEqual(
                    response.status_code,
                    status.HTTP_401_UNAUTHORIZED,
                )
                self.assertEqual(
                    response.data["message"],
                    "Please login to continue.",
                )
                self.assertEqual(
                    response.data["error_type"],
                    "authentication_error",
                )

    def test_permission_error_returns_safe_message(self):
        response = self.handle_exception(PermissionDenied())

        self.assertEqual(
            response.status_code,
            status.HTTP_403_FORBIDDEN,
        )
        self.assertEqual(
            response.data["message"],
            "You do not have permission to perform this action.",
        )
        self.assertEqual(
            response.data["error_type"],
            "permission_error",
        )

    def test_not_found_returns_friendly_message(self):
        response = self.handle_exception(NotFound())

        self.assertEqual(
            response.status_code,
            status.HTTP_404_NOT_FOUND,
        )
        self.assertEqual(
            response.data["message"],
            "The requested information was not found.",
        )
        self.assertEqual(
            response.data["error_type"],
            "not_found",
        )

    def test_throttled_error_returns_friendly_message(self):
        response = self.handle_exception(Throttled(wait=60))

        self.assertEqual(
            response.status_code,
            status.HTTP_429_TOO_MANY_REQUESTS,
        )
        self.assertEqual(
            response.data["message"],
            "Too many requests. Please try again later.",
        )
        self.assertEqual(
            response.data["error_type"],
            "rate_limit",
        )

    def test_unexpected_error_hides_technical_details(self):
        try:
            raise RuntimeError("SECRET_DATABASE_PATH")
        except RuntimeError as exc:
            response = self.handle_exception(exc)

        self.assertEqual(
            response.status_code,
            status.HTTP_500_INTERNAL_SERVER_ERROR,
        )
        self.assertEqual(response.data["success"], False)
        self.assertEqual(
            response.data["message"],
            "Something went wrong. Please try again later.",
        )
        self.assertNotIn(
            "SECRET_DATABASE_PATH",
            str(response.data),
        )
