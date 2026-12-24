
from django.urls import path

from .views import (
    BillListCreateView,
    BillDetailView,
    BillPaymentListCreateView,
)

urlpatterns = [
    path(
        "",
        BillListCreateView.as_view(),
        name="bill-list-create",
    ),
    path(
        "<int:pk>/",
        BillDetailView.as_view(),
        name="bill-detail",
    ),
    path(
        "<int:bill_id>/payments/",
        BillPaymentListCreateView.as_view(),
        name="bill-payment-list-create",
    ),
]
