import hashlib
import json

from django.db import IntegrityError, transaction as db_transaction

from rest_framework import status
from rest_framework.renderers import JSONRenderer
from rest_framework.response import Response

from .models import IdempotencyRecord


def get_request_hash(request):
    """Create a stable hash of the incoming request body."""

    payload = json.dumps(
        request.data,
        sort_keys=True,
        separators=(",", ":"),
        default=str,
    )

    return hashlib.sha256(
        payload.encode("utf-8")
    ).hexdigest()


def execute_idempotent_create(view, request, scope, callback):
    """
    Execute a create request exactly once per user, scope and key.

    Requests without an Idempotency-Key continue normally.
    """

    key = request.headers.get("Idempotency-Key")

    if key is None:
        return callback()

    key = key.strip()

    if not key:
        return Response(
            {"detail": "Idempotency-Key cannot be empty."},
            status=status.HTTP_400_BAD_REQUEST,
        )

    if len(key) > 255:
        return Response(
            {"detail": "Idempotency-Key cannot exceed 255 characters."},
            status=status.HTTP_400_BAD_REQUEST,
        )

    request_hash = get_request_hash(request)
    user = request.user

    with db_transaction.atomic():

        try:
            # A savepoint allows us to recover from a unique-key collision.
            with db_transaction.atomic():
                record = IdempotencyRecord.objects.create(
                    user=user,
                    scope=scope,
                    key=key,
                    request_hash=request_hash,
                )

        except IntegrityError:
            record = IdempotencyRecord.objects.filter(
                user=user,
                scope=scope,
                key=key,
            ).first()

            if record is None:
                raise

            if record.request_hash != request_hash:
                return Response(
                    {
                        "detail": (
                            "This Idempotency-Key was already used "
                            "with a different request."
                        )
                    },
                    status=status.HTTP_409_CONFLICT,
                )

            if record.response_status is None:
                return Response(
                    {
                        "detail": (
                            "The original request has not completed. "
                            "Please retry shortly."
                        )
                    },
                    status=status.HTTP_409_CONFLICT,
                )

            return Response(
                record.response_body,
                status=record.response_status,
            )

        response = callback()

        # Store successful responses only.
        if 200 <= response.status_code < 300:
            rendered = JSONRenderer().render(response.data)

            record.response_body = json.loads(
                rendered.decode("utf-8")
            )
            record.response_status = response.status_code

            record.save(
                update_fields=[
                    "response_body",
                    "response_status",
                ]
            )

        else:
            # A failed validation must not permanently consume the key.
            record.delete()

        return response