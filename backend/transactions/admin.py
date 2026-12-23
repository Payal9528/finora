
from django.contrib import admin
from .models import (
    Category,
    Transaction,
    RecurringTransaction,
    Transfer,
    TransactionTag,
)


@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ("id", "name", "category_type", "user", "is_default")
    search_fields = ("name",)
    list_filter = ("category_type", "is_default")


@admin.register(Transaction)
class TransactionAdmin(admin.ModelAdmin):
    list_display = (
        "id", "title", "user", "transaction_type",
        "amount_paise", "account", "transaction_date"
    )
    search_fields = ("title", "note")
    list_filter = ("transaction_type", "transaction_date")


@admin.register(RecurringTransaction)
class RecurringTransactionAdmin(admin.ModelAdmin):
    list_display = (
        "id", "title", "user", "amount_paise",
        "frequency", "next_due_date", "is_active"
    )
    list_filter = ("frequency", "is_active")


@admin.register(Transfer)
class TransferAdmin(admin.ModelAdmin):
    list_display = (
        "id", "user", "from_account",
        "to_account", "amount_paise", "transfer_date"
    )


@admin.register(TransactionTag)
class TransactionTagAdmin(admin.ModelAdmin):
    list_display = ("id", "name", "transaction", "user", "color")
    search_fields = ("name",)
