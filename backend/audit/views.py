
from rest_framework import generics, permissions
from rest_framework.exceptions import ValidationError

from .models import AuditLog
from .serializers import AuditLogSerializer


class AuditLogListView(generics.ListAPIView):
    serializer_class = AuditLogSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = AuditLog.objects.filter(
            user=self.request.user
        ).order_by("-created_at", "-id")

        action = self.request.query_params.get("action")
        model_name = self.request.query_params.get("model")

        if action:
            valid_actions = {
                choice[0]
                for choice in AuditLog.ACTION_CHOICES
            }

            if action not in valid_actions:
                raise ValidationError({
                    "action": "Invalid audit action."
                })

            queryset = queryset.filter(action=action)

        if model_name:
            if len(model_name) > 100:
                raise ValidationError({
                    "model": "Model filter is too long."
                })

            queryset = queryset.filter(
                model_name__iexact=model_name
            )

        return queryset
