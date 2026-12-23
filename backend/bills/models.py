from django.conf import settings
from django.db import models


class Bill(models.Model):

    BILL_TYPES = [
        ("electricity", "Electricity"),
        ("water", "Water"),
        ("internet", "Internet"),
        ("mobile", "Mobile"),
        ("rent", "Rent"),
        ("emi", "EMI"),
        ("subscription", "Subscription"),
        ("other", "Other"),
    ]

    REPEAT_FREQUENCIES = [
        ("none", "One Time"),
        ("monthly", "Monthly"),
        ("quarterly", "Quarterly"),
        ("yearly", "Yearly"),
    ]

    STATUS_CHOICES = [
        ("pending", "Pending"),
        ("paid", "Paid"),
        ("overdue", "Overdue"),
    ]

    title = models.CharField(max_length=150)
    bill_type = models.CharField(max_length=20, choices=BILL_TYPES)
    amount_paise = models.BigIntegerField()
    due_date = models.DateField()
    repeat_frequency = models.CharField(max_length=20, choices=REPEAT_FREQUENCIES, default="none")
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="pending")
    reminder_enabled = models.BooleanField(default=True)
    notes = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="bills",
    )

    def __str__(self):
        return self.title


class BillPayment(models.Model):

    amount_paise = models.BigIntegerField()
    paid_date = models.DateField()
    note = models.CharField(max_length=255, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    bill = models.ForeignKey(
        Bill,
        on_delete=models.CASCADE,
        related_name="payments",
    )

    transaction = models.ForeignKey(
        "transactions.Transaction",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="bill_payments",
    )

    def __str__(self):
        return f"{self.bill.title} - {self.amount_paise}"
