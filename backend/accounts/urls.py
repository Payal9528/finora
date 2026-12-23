
from django.urls import path

from .views import (
    AccountListCreateView,
    AccountDetailView,
    AccountArchiveView,
    AccountRestoreView,
    AccountAdjustmentListCreateView,
)

urlpatterns = [
    path(
        "",
        AccountListCreateView.as_view(),
        name="account-list-create",
    ),
    path(
        "<int:pk>/",
        AccountDetailView.as_view(),
        name="account-detail",
    ),
    path(
        "<int:pk>/archive/",
        AccountArchiveView.as_view(),
        name="account-archive",
    ),
    path(
        "<int:pk>/restore/",
        AccountRestoreView.as_view(),
        name="account-restore",
    ),
    path(
        "<int:pk>/adjustments/",
        AccountAdjustmentListCreateView.as_view(),
        name="account-adjustments",
    ),
]
