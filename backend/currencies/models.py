
from django.db import models


class ExchangeRate(models.Model):

    base_currency = models.CharField(max_length=3)

    target_currency = models.CharField(max_length=3)

    rate = models.DecimalField(
        max_digits=20,
        decimal_places=8
    )

    provider = models.CharField(max_length=100, blank=True)

    fetched_at = models.DateTimeField()

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["base_currency", "target_currency"],
                name="unique_currency_pair"
            )
        ]

    class Meta:
        ordering = ["-fetched_at"]

    def __str__(self):
        return (
            f"1 {self.base_currency} = "
            f"{self.rate} {self.target_currency}"
        )
