
from django.urls import path

from .views import (
    TransactionListCreateView,
    TransactionDetailView,
    TransferListCreateView,
    TransferDetailView,
)

urlpatterns = [
    # Transactions
    path(
        "",
        TransactionListCreateView.as_view(),
        name="transaction-list-create",
    ),
    path(
        "<int:pk>/",
        TransactionDetailView.as_view(),
        name="transaction-detail",
    ),

    # Account Transfers
    path(
        "transfers/",
        TransferListCreateView.as_view(),
        name="transfer-list-create",
    ),
    path(
        "transfers/<int:pk>/",
        TransferDetailView.as_view(),
        name="transfer-detail",
    ),
]
