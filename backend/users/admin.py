from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from .models import User


@admin.register(User)
class CustomUserAdmin(UserAdmin):
    list_display = (
        "id",
        "username",
        "email",
        "phone_number",
        "preferred_currency",
        "preferred_language",
        "is_staff",
        "is_active",
    )

    search_fields = ("username", "email", "phone_number")

    fieldsets = UserAdmin.fieldsets + (
        ("FINORA Profile", {
            "fields": (
                "phone_number",
                "preferred_currency",
                "preferred_language",
            )
        }),
    )
