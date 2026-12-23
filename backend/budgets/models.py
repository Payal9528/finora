
from django.conf import settings
from django.db import models


class Budget(models.Model):

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="budgets"
    )

    category = models.ForeignKey(
        "transactions.Category",
        on_delete=models.PROTECT,
        related_name="budgets"
    )

    name = models.CharField(max_length=100)

    amount_paise = models.BigIntegerField()

    start_date = models.DateField()

    end_date = models.DateField()

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)

    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.name
