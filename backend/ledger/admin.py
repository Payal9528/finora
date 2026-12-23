
from django.contrib import admin

from .models import LedgerAccount, JournalEntry, JournalLine


@admin.register(LedgerAccount)
class LedgerAccountAdmin(admin.ModelAdmin):
    list_display = (
        "code",
        "name",
        "user",
        "account_type",
        "currency_code",
        "is_active",
    )
    list_filter = ("account_type", "currency_code", "is_active")
    search_fields = ("code", "name", "user__username")


class JournalLineInline(admin.TabularInline):
    model = JournalLine
    extra = 0
    can_delete = False
    readonly_fields = (
        "ledger_account",
        "debit_paise",
        "credit_paise",
        "description",
        "created_at",
    )


@admin.register(JournalEntry)
class JournalEntryAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "user",
        "description",
        "currency_code",
        "status",
        "entry_date",
        "posted_at",
    )
    list_filter = ("status", "currency_code")
    search_fields = ("description", "source_type", "source_id")
    readonly_fields = (
        "user",
        "description",
        "currency_code",
        "entry_date",
        "status",
        "source_type",
        "source_id",
        "reversal_of",
        "created_at",
        "posted_at",
    )
    inlines = [JournalLineInline]


@admin.register(JournalLine)
class JournalLineAdmin(admin.ModelAdmin):
    list_display = (
        "entry",
        "ledger_account",
        "debit_paise",
        "credit_paise",
    )
    readonly_fields = (
        "entry",
        "ledger_account",
        "debit_paise",
        "credit_paise",
        "description",
        "created_at",
    )
