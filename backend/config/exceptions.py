
import logging

from django.core.exceptions import ValidationError as DjangoValidationError

from rest_framework import status
from rest_framework.exceptions import (
    AuthenticationFailed,
    NotAuthenticated,
    NotFound,
    PermissionDenied,
    Throttled,
    ValidationError,
)
from rest_framework.response import Response
from rest_framework.views import exception_handler


logger = logging.getLogger("finora.exceptions")


def get_friendly_message(exc):
    """
    Return a safe, user-friendly message for known API errors.
    """

    if isinstance(exc, ValidationError):
        return "Please check your input and try again."

    if isinstance(exc, (NotAuthenticated, AuthenticationFailed)):
        return "Please login to continue."

    if isinstance(exc, PermissionDenied):
        return "You do not have permission to perform this action."

    if isinstance(exc, NotFound):
        return "The requested information was not found."

    if isinstance(exc, Throttled):
        return "Too many requests. Please try again later."

    return "Something went wrong. Please try again."


def custom_exception_handler(exc, context):
    """
    FINORA custom API exception handler.

    Converts technical API errors into consistent responses.
    """

    # Convert Django validation errors into DRF validation errors.
    if isinstance(exc, DjangoValidationError):
        if hasattr(exc, "message_dict"):
            detail = exc.message_dict
        else:
            detail = exc.messages

        exc = ValidationError(detail)

    response = exception_handler(exc, context)

    if response is None:
        # Unexpected errors must be logged.
        request = context.get("request")
        view = context.get("view")

        logger.exception(
            "Unhandled FINORA API exception",
            extra={
                "path": getattr(request, "path", None),
                "method": getattr(request, "method", None),
                "view": view.__class__.__name__ if view else None,
            },
        )

        return Response(
            {
                "success": False,
                "message": "Something went wrong. Please try again later.",
                "error_type": "server_error",
                "errors": None,
            },
            status=status.HTTP_500_INTERNAL_SERVER_ERROR,
        )

    message = get_friendly_message(exc)

    error_type = "api_error"

    if isinstance(exc, ValidationError):
        error_type = "validation_error"
    elif isinstance(exc, (NotAuthenticated, AuthenticationFailed)):
        error_type = "authentication_error"
    elif isinstance(exc, PermissionDenied):
        error_type = "permission_error"
    elif isinstance(exc, NotFound):
        error_type = "not_found"
    elif isinstance(exc, Throttled):
        error_type = "rate_limit"

    return Response(
        {
            "success": False,
            "message": message,
            "error_type": error_type,
            "errors": response.data,
        },
        status=response.status_code,
        headers=response.headers,
    )
