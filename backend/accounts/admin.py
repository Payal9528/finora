from django.contrib import admin
from .models import Account, AccountBalanceHistory


@admin.register(Account)
class AccountAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "name",
        "user",
        "account_type",
        "currency_code",
        "opening_balance_paise",
        "is_active",
    )
    search_fields = ("name", "user__username")
    list_filter = ("account_type", "currency_code", "is_active")


@admin.register(AccountBalanceHistory)
class AccountBalanceHistoryAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "account",
        "balance_paise",
        "recorded_at",
        "note",
    )
    search_fields = ("account__name", "note")
    list_filter = ("recorded_at",)

