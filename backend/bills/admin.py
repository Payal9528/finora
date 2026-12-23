from django.contrib import admin
from .models import Bill, BillPayment


@admin.register(Bill)
class BillAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "title",
        "user",
        "bill_type",
        "amount_paise",
        "due_date",
        "status",
    )
    search_fields = ("title", "user__username")
    list_filter = ("bill_type", "status", "due_date")


@admin.register(BillPayment)
class BillPaymentAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "bill",
        "amount_paise",
        "paid_date",
        "transaction",
    )
    search_fields = ("bill__title", "note")
    list_filter = ("paid_date",)
