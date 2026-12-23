
from rest_framework import serializers

from .models import AuditLog


class AuditLogSerializer(serializers.ModelSerializer):

    class Meta:
        model = AuditLog

        fields = [
            "id",
            "action",
            "model_name",
            "object_id",
            "description",
            "reason",
            "before_data",
            "after_data",
            "ip_address",
            "request_method",
            "request_path",
            "created_at",
        ]

        read_only_fields = fields
