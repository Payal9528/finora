
from django.conf import settings
from django.db import models


class SavingsGoal(models.Model):

    GOAL_STATUS = [
        ("active", "Active"),
        ("completed", "Completed"),
        ("paused", "Paused"),
        ("cancelled", "Cancelled"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="savings_goals"
    )

    name = models.CharField(max_length=150)

    description = models.TextField(blank=True)

    target_amount_paise = models.BigIntegerField()

    saved_amount_paise = models.BigIntegerField(default=0)

    start_date = models.DateField()

    target_date = models.DateField(null=True, blank=True)

    status = models.CharField(
        max_length=20,
        choices=GOAL_STATUS,
        default="active"
    )

    icon = models.CharField(max_length=50, blank=True)

    created_at = models.DateTimeField(auto_now_add=True)

    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.name


class SavingsContribution(models.Model):

    goal = models.ForeignKey(
        SavingsGoal,
        on_delete=models.CASCADE,
        related_name="contributions"
    )

    amount_paise = models.BigIntegerField()

    contribution_date = models.DateField()

    note = models.CharField(max_length=255, blank=True)

    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.goal.name} - {self.amount_paise}"
