
from django.conf import settings
from django.db import models


class Account(models.Model):

    ACCOUNT_TYPES = [
        ("cash", "Cash"),
        ("bank", "Bank Account"),
        ("upi", "UPI"),
        ("wallet", "Wallet"),
        ("credit_card", "Credit Card"),
        ("savings", "Savings"),
        ("other", "Other"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="accounts"
    )

    name = models.CharField(max_length=100)

    account_type = models.CharField(
        max_length=20,
        choices=ACCOUNT_TYPES,
        default="cash"
    )

    currency_code = models.CharField(
        max_length=3,
        default="INR"
    )

    opening_balance_paise = models.BigIntegerField(default=0)

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)

    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["user", "name"],
                name="unique_account_name_per_user"
            )
        ]

    def __str__(self):
        return f"{self.name} - {self.user.username}"


class AccountBalanceHistory(models.Model):

    account = models.ForeignKey(
        Account,
        on_delete=models.CASCADE,
        related_name="balance_history"
    )

    balance_paise = models.BigIntegerField()

    recorded_at = models.DateTimeField()

    note = models.CharField(max_length=255, blank=True)

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-recorded_at"]

    def __str__(self):
        return f"{self.account.name} - {self.balance_paise}"


class AccountAdjustment(models.Model):

    account = models.ForeignKey(
        Account,
        on_delete=models.PROTECT,
        related_name="adjustments",
    )

    amount_paise = models.BigIntegerField()

    reason = models.CharField(max_length=255)

    adjustment_date = models.DateTimeField()

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-adjustment_date", "-id"]

        constraints = [
            models.CheckConstraint(
                condition=~models.Q(amount_paise=0),
                name="account_adjustment_amount_not_zero",
            ),
        ]

    def __str__(self):
        return (
            f"{self.account.name} - "
            f"{self.amount_paise} paise - "
            f"{self.reason}"
        )
