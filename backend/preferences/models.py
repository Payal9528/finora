
from django.conf import settings
from django.db import models


class UserPreference(models.Model):

    THEME_CHOICES = [
        ("light", "Light"),
        ("dark", "Dark"),
        ("system", "System Default"),
    ]

    DATE_FORMAT_CHOICES = [
        ("DD-MM-YYYY", "DD-MM-YYYY"),
        ("MM-DD-YYYY", "MM-DD-YYYY"),
        ("YYYY-MM-DD", "YYYY-MM-DD"),
    ]

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="preferences"
    )

    theme = models.CharField(
        max_length=10,
        choices=THEME_CHOICES,
        default="system"
    )

    date_format = models.CharField(
        max_length=15,
        choices=DATE_FORMAT_CHOICES,
        default="DD-MM-YYYY"
    )

    week_starts_on = models.PositiveSmallIntegerField(default=1)

    transaction_notifications = models.BooleanField(default=True)

    budget_alerts = models.BooleanField(default=True)

    bill_reminders = models.BooleanField(default=True)

    savings_notifications = models.BooleanField(default=True)

    email_notifications = models.BooleanField(default=True)

    push_notifications = models.BooleanField(default=True)

    compact_mode = models.BooleanField(default=False)

    created_at = models.DateTimeField(auto_now_add=True)

    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.username} preferences"
