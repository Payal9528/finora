
from django.conf import settings
from django.db import models


class Loan(models.Model):

    LOAN_TYPES = [
        ("personal", "Personal Loan"),
        ("education", "Education Loan"),
        ("home", "Home Loan"),
        ("car", "Car Loan"),
        ("business", "Business Loan"),
        ("other", "Other"),
    ]

    LOAN_STATUSES = [
        ("active", "Active"),
        ("completed", "Completed"),
        ("closed", "Closed"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="loans"
    )

    name = models.CharField(max_length=150)

    lender_name = models.CharField(max_length=150, blank=True)

    loan_type = models.CharField(
        max_length=20,
        choices=LOAN_TYPES
    )

    principal_amount_paise = models.BigIntegerField()

    interest_rate = models.DecimalField(
        max_digits=7,
        decimal_places=4,
        default=0
    )

    tenure_months = models.PositiveIntegerField()

    emi_amount_paise = models.BigIntegerField()

    start_date = models.DateField()

    end_date = models.DateField(null=True, blank=True)

    status = models.CharField(
        max_length=20,
        choices=LOAN_STATUSES,
        default="active"
    )

    notes = models.TextField(blank=True)

    created_at = models.DateTimeField(auto_now_add=True)

    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.name

class EMIPayment(models.Model):

    PAYMENT_STATUSES = [
        ("pending", "Pending"),
        ("paid", "Paid"),
        ("overdue", "Overdue"),
    ]

    loan = models.ForeignKey(
        Loan,
        on_delete=models.CASCADE,
        related_name="emi_payments"
    )

    amount_paise = models.BigIntegerField()

    due_date = models.DateField()

    paid_date = models.DateField(null=True, blank=True)

    status = models.CharField(
        max_length=20,
        choices=PAYMENT_STATUSES,
        default="pending"
    )

    transaction = models.ForeignKey(
        "transactions.Transaction",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="emi_payments"
    )

    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.loan.name} - {self.due_date}"
