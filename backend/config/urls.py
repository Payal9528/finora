
"""
URL configuration for FINORA project.
"""

from django.contrib import admin
from django.urls import path, include
from django.contrib.auth import views as auth_views


urlpatterns = [
    path("admin/", admin.site.urls),

    # Authentication APIs
    path("api/auth/", include("users.urls")),

    # Password Reset
    path(
        "api/auth/reset/<uidb64>/<token>/",
        auth_views.PasswordResetConfirmView.as_view(),
        name="password_reset_confirm",
    ),

    path(
        "api/auth/reset/complete/",
        auth_views.PasswordResetCompleteView.as_view(),
        name="password_reset_complete",
    ),

    # Transactions APIs
    path("api/transactions/", include("transactions.urls")),

    # Accounts APIs
    path("api/accounts/", include("accounts.urls")),

    # Audit APIs
    path("api/audit/", include("audit.urls")),

    # Bills APIs
    path("api/bills/", include("bills.urls")),
]
