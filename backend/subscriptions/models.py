
from django.conf import settings
from django.db import models


class Subscription(models.Model):

    PLAN_TYPES = [
        ("free", "Free"),
        ("premium_monthly", "Premium Monthly"),
        ("premium_yearly", "Premium Yearly"),
    ]

    SUBSCRIPTION_STATUSES = [
        ("active", "Active"),
        ("expired", "Expired"),
        ("cancelled", "Cancelled"),
        ("trial", "Trial"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="subscriptions"
    )

    plan_type = models.CharField(
        max_length=30,
        choices=PLAN_TYPES,
        default="free"
    )

    status = models.CharField(
        max_length=20,
        choices=SUBSCRIPTION_STATUSES,
        default="active"
    )

    start_date = models.DateTimeField()

    end_date = models.DateTimeField(null=True, blank=True)

    auto_renew = models.BooleanField(default=False)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.username} - {self.plan_type}"

class SubscriptionPayment(models.Model):

    PAYMENT_STATUSES = [
        ("pending", "Pending"),
        ("successful", "Successful"),
        ("failed", "Failed"),
        ("refunded", "Refunded"),
    ]

    subscription = models.ForeignKey(
        Subscription,
        on_delete=models.CASCADE,
        related_name="payments"
    )

    amount_paise = models.PositiveBigIntegerField()

    currency_code = models.CharField(max_length=3, default="INR")

    payment_status = models.CharField(
        max_length=20,
        choices=PAYMENT_STATUSES,
        default="pending"
    )

    payment_provider = models.CharField(max_length=50, blank=True)

    provider_reference = models.CharField(max_length=150, blank=True)

    paid_at = models.DateTimeField(null=True, blank=True)

    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.subscription.user.username} - {self.amount_paise}"
