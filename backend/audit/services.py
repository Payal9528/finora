
from django.core.exceptions import ValidationError
from django.db import transaction
from django.utils import timezone

from .models import AuditLog


SENSITIVE_FIELDS = {
    "password",
    "password_hash",
    "token",
    "access_token",
    "refresh_token",
    "secret",
    "secret_key",
    "api_key",
    "card_number",
    "cvv",
    "pin",
}


def get_model_snapshot(instance):
    """
    Create a JSON-safe snapshot of an object's concrete fields.
    Sensitive fields are excluded.
    """

    if instance is None:
        return None

    snapshot = {}

    for field in instance._meta.concrete_fields:
        field_name = field.name.lower()

        if field_name in SENSITIVE_FIELDS:
            continue

        if field_name.endswith("_password"):
            continue

        if field_name.endswith("_token"):
            continue

        if field_name.endswith("_secret"):
            continue

        value = getattr(instance, field.attname)

        if hasattr(value, "isoformat"):
            value = value.isoformat()

        elif value is not None and not isinstance(
            value,
            (str, int, float, bool),
        ):
            value = str(value)

        snapshot[field.name] = value

    return snapshot


def get_request_ip(request):
    """
    Use the direct remote address.

    Forwarded headers should only be trusted after proxy
    configuration has been verified.
    """

    if request is None:
        return None

    return request.META.get("REMOTE_ADDR")


@transaction.atomic
def create_audit_log(
    *,
    user,
    action,
    instance=None,
    before_data=None,
    after_data=None,
    reason="",
    request=None,
    description="",
):
    """
    Create an audit record inside the current database transaction.

    Call this service from the same atomic transaction as the
    financial operation being recorded.
    """

    allowed_actions = {
        choice[0]
        for choice in AuditLog.ACTION_CHOICES
    }

    if action not in allowed_actions:
        raise ValidationError("Invalid audit action.")

    if instance is not None:
        model_name = instance._meta.label
        object_id = str(instance.pk)
    else:
        model_name = ""
        object_id = ""

    if after_data is None and instance is not None:
        after_data = get_model_snapshot(instance)

    request_method = ""
    request_path = ""

    if request is not None:
        request_method = request.method[:10]
        request_path = request.path[:500]

    return AuditLog.objects.create(
        user=user if getattr(user, "is_authenticated", False) else None,
        action=action,
        model_name=model_name,
        object_id=object_id,
        description=description,
        reason=reason[:255],
        before_data=before_data,
        after_data=after_data,
        ip_address=get_request_ip(request),
        request_method=request_method,
        request_path=request_path,
    )
