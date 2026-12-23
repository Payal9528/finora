
from django.conf import settings
from django.core.serializers.json import DjangoJSONEncoder
from django.db import models


class AuditLog(models.Model):

    ACTION_CHOICES = [
        ("login", "Login"),
        ("logout", "Logout"),
        ("create", "Create"),
        ("update", "Update"),
        ("delete", "Delete"),
        ("void", "Void"),
        ("password_change", "Password Change"),
        ("security", "Security Event"),
        ("other", "Other"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="audit_logs",
    )

    action = models.CharField(
        max_length=30,
        choices=ACTION_CHOICES,
    )

    model_name = models.CharField(
        max_length=100,
        blank=True,
    )

    object_id = models.CharField(
        max_length=100,
        blank=True,
    )

    description = models.TextField(blank=True)

    reason = models.CharField(
        max_length=255,
        blank=True,
        default="",
    )

    before_data = models.JSONField(
        null=True,
        blank=True,
        encoder=DjangoJSONEncoder,
    )

    after_data = models.JSONField(
        null=True,
        blank=True,
        encoder=DjangoJSONEncoder,
    )

    ip_address = models.GenericIPAddressField(
        null=True,
        blank=True,
    )

    request_method = models.CharField(
        max_length=10,
        blank=True,
    )

    request_path = models.CharField(
        max_length=500,
        blank=True,
    )

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at", "-id"]
        indexes = [
            models.Index(
                fields=["user", "-created_at"],
                name="audit_user_created_idx",
            ),
            models.Index(
                fields=["model_name", "object_id"],
                name="audit_object_idx",
            ),
        ]

    def __str__(self):
        return (
            f"{self.action} - "
            f"{self.model_name} - "
            f"{self.object_id}"
        )
