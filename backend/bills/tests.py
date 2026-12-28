
from datetime import timedelta

from django.contrib.auth import get_user_model
from django.utils import timezone

from rest_framework import status
from rest_framework.test import APITestCase, APIClient

from accounts.models import Account
from transactions.models import Transaction

from .models import Bill, BillPayment


User = get_user_model()


class BillAPITests(APITestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            username="bill_user",
            email="billuser@example.com",
            password="TestPassword123!",
        )

        self.other_user = User.objects.create_user(
            username="other_user",
            email="otheruser@example.com",
            password="TestPassword123!",
        )

        self.account = Account.objects.create(
            user=self.user,
            name="Main Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        self.other_account = Account.objects.create(
            user=self.other_user,
            name="Other Bank",
            account_type="bank",
            currency_code="INR",
            opening_balance_paise=100000,
        )

        self.client = APIClient()
        self.client.force_authenticate(user=self.user)

        self.bill = Bill.objects.create(
            user=self.user,
            title="Electricity Bill",
            bill_type="electricity",
            amount_paise=50000,
            due_date=timezone.localdate() + timedelta(days=10),
            repeat_frequency="monthly",
        )

    def test_authenticated_user_can_create_bill(self):
        response = self.client.post(
            "/api/bills/",
            {
                "title": "Internet Bill",
                "bill_type": "internet",
                "amount_paise": 20000,
                "due_date": str(timezone.localdate() + timedelta(days=5)),
                "repeat_frequency": "monthly",
                "reminder_enabled": True,
                "notes": "Monthly internet payment",
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(
            Bill.objects.filter(
                user=self.user,
                title="Internet Bill",
            ).exists()
        )

    def test_user_cannot_access_another_users_bill(self):
        response = self.client.get(
            f"/api/bills/{self.create_other_user_bill().pk}/"
        )

        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_user_cannot_create_bill_with_zero_amount(self):
        response = self.client.post(
            "/api/bills/",
            {
                "title": "Invalid Bill",
                "bill_type": "electricity",
                "amount_paise": 0,
                "due_date": str(timezone.localdate()),
                "repeat_frequency": "none",
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_user_can_make_partial_bill_payment(self):
        response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.account.pk,
                "amount_paise": 20000,
                "paid_date": str(timezone.localdate()),
                "note": "Partial payment",
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(
            BillPayment.objects.filter(bill=self.bill).count(),
            1,
        )
        self.assertEqual(response.data["amount_paise"], 20000)

        self.bill.refresh_from_db()
        self.assertEqual(BillPayment.objects.filter(bill=self.bill).count(), 1)

    def test_full_payment_marks_bill_as_paid(self):
        response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.account.pk,
                "amount_paise": 50000,
                "paid_date": str(timezone.localdate()),
                "note": "Full payment",
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        bill_response = self.client.get(f"/api/bills/{self.bill.pk}/")

        self.assertEqual(bill_response.status_code, status.HTTP_200_OK)
        self.assertEqual(bill_response.data["status"], "paid")

    def test_payment_creates_expense_transaction(self):
        response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.account.pk,
                "amount_paise": 10000,
                "paid_date": str(timezone.localdate()),
                "note": "Electricity payment",
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        transaction = Transaction.objects.get(
            pk=response.data["transaction"]
        )

        self.assertEqual(transaction.user, self.user)
        self.assertEqual(transaction.account, self.account)
        self.assertEqual(transaction.transaction_type, "expense")
        self.assertEqual(transaction.amount_paise, 10000)

    def test_payment_deducts_account_balance(self):
        from transactions.services import get_account_balance_paise

        initial_balance = get_account_balance_paise(self.account)

        response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.account.pk,
                "amount_paise": 10000,
                "paid_date": str(timezone.localdate()),
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        final_balance = get_account_balance_paise(self.account)

        self.assertEqual(initial_balance - final_balance, 10000)

    def test_payment_cannot_exceed_remaining_bill_amount(self):
        response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.account.pk,
                "amount_paise": 60000,
                "paid_date": str(timezone.localdate()),
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(
            BillPayment.objects.filter(bill=self.bill).count(),
            0,
        )

    def test_payment_cannot_use_another_users_account(self):
        response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.other_account.pk,
                "amount_paise": 10000,
                "paid_date": str(timezone.localdate()),
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(
            BillPayment.objects.filter(bill=self.bill).count(),
            0,
        )

    def test_insufficient_balance_rejects_payment(self):
        response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.account.pk,
                "amount_paise": 200000,
                "paid_date": str(timezone.localdate()),
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(
            BillPayment.objects.filter(bill=self.bill).count(),
            0,
        )

    def test_user_cannot_delete_bill_with_payment_history(self):
        BillPayment.objects.create(
            bill=self.bill,
            amount_paise=10000,
            paid_date=timezone.localdate(),
        )

        response = self.client.delete(f"/api/bills/{self.bill.pk}/")

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertTrue(Bill.objects.filter(pk=self.bill.pk).exists())

    # Idempotency tests

    def test_same_idempotency_key_does_not_create_duplicate_payment(self):
        from transactions.services import get_account_balance_paise

        url = f"/api/bills/{self.bill.pk}/payments/"

        payload = {
            "account": self.account.pk,
            "amount_paise": 10000,
            "paid_date": str(timezone.localdate()),
            "note": "Idempotency test",
        }

        headers = {
            "HTTP_IDEMPOTENCY_KEY": "bill-payment-test-001"
        }

        initial_balance = get_account_balance_paise(self.account)

        first_response = self.client.post(
            url, payload, format="json", **headers
        )

        second_response = self.client.post(
            url, payload, format="json", **headers
        )

        self.assertEqual(first_response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(second_response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(first_response.data, second_response.data)

        self.assertEqual(BillPayment.objects.filter(bill=self.bill).count(), 1)
        self.assertEqual(Transaction.objects.filter(user=self.user).count(), 1)

        final_balance = get_account_balance_paise(self.account)
        self.assertEqual(initial_balance - final_balance, 10000)

    def test_same_idempotency_key_with_different_payload_returns_409(self):
        url = f"/api/bills/{self.bill.pk}/payments/"
        headers = {"HTTP_IDEMPOTENCY_KEY": "bill-payment-test-002"}

        first_response = self.client.post(
            url,
            {
                "account": self.account.pk,
                "amount_paise": 10000,
                "paid_date": str(timezone.localdate()),
            },
            format="json",
            **headers,
        )

        second_response = self.client.post(
            url,
            {
                "account": self.account.pk,
                "amount_paise": 15000,
                "paid_date": str(timezone.localdate()),
            },
            format="json",
            **headers,
        )

        self.assertEqual(first_response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(second_response.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(BillPayment.objects.filter(bill=self.bill).count(), 1)
        self.assertEqual(Transaction.objects.filter(user=self.user).count(), 1)

    def test_different_idempotency_keys_create_separate_payments(self):
        url = f"/api/bills/{self.bill.pk}/payments/"

        payload = {
            "account": self.account.pk,
            "amount_paise": 10000,
            "paid_date": str(timezone.localdate()),
        }

        first_response = self.client.post(
            url,
            payload,
            format="json",
            HTTP_IDEMPOTENCY_KEY="bill-payment-test-003",
        )

        second_response = self.client.post(
            url,
            payload,
            format="json",
            HTTP_IDEMPOTENCY_KEY="bill-payment-test-004",
        )

        self.assertEqual(first_response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(second_response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(BillPayment.objects.filter(bill=self.bill).count(), 2)
        self.assertEqual(Transaction.objects.filter(user=self.user).count(), 2)

    def test_failed_payment_does_not_consume_idempotency_key(self):
        url = f"/api/bills/{self.bill.pk}/payments/"
        headers = {"HTTP_IDEMPOTENCY_KEY": "bill-payment-test-005"}

        invalid_response = self.client.post(
            url,
            {
                "account": self.account.pk,
                "amount_paise": 60000,
                "paid_date": str(timezone.localdate()),
            },
            format="json",
            **headers,
        )

        self.assertEqual(
            invalid_response.status_code,
            status.HTTP_400_BAD_REQUEST,
        )

        valid_response = self.client.post(
            url,
            {
                "account": self.account.pk,
                "amount_paise": 10000,
                "paid_date": str(timezone.localdate()),
            },
            format="json",
            **headers,
        )

        self.assertEqual(valid_response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(BillPayment.objects.filter(bill=self.bill).count(), 1)
        self.assertEqual(Transaction.objects.filter(user=self.user).count(), 1)

    # Bill payment transaction protection tests

    def test_bill_payment_transaction_cannot_be_updated_directly(self):
        from transactions.services import get_account_balance_paise

        payment_response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.account.pk,
                "amount_paise": 10000,
                "paid_date": str(timezone.localdate()),
                "note": "Protected payment",
            },
            format="json",
        )

        self.assertEqual(
            payment_response.status_code,
            status.HTTP_201_CREATED,
        )

        payment = BillPayment.objects.get(bill=self.bill)
        linked_transaction = payment.transaction

        initial_balance = get_account_balance_paise(self.account)

        update_response = self.client.patch(
            f"/api/transactions/{linked_transaction.pk}/",
            {
                "amount_paise": 15000,
            },
            format="json",
        )

        self.assertEqual(
            update_response.status_code,
            status.HTTP_400_BAD_REQUEST,
        )

        linked_transaction.refresh_from_db()
        payment.refresh_from_db()

        self.assertEqual(linked_transaction.amount_paise, 10000)
        self.assertFalse(linked_transaction.is_voided)
        self.assertEqual(payment.amount_paise, 10000)
        self.assertEqual(
            get_account_balance_paise(self.account),
            initial_balance,
        )

    def test_bill_payment_transaction_cannot_be_voided_directly(self):
        from transactions.services import get_account_balance_paise

        payment_response = self.client.post(
            f"/api/bills/{self.bill.pk}/payments/",
            {
                "account": self.account.pk,
                "amount_paise": 10000,
                "paid_date": str(timezone.localdate()),
                "note": "Protected payment",
            },
            format="json",
        )

        self.assertEqual(
            payment_response.status_code,
            status.HTTP_201_CREATED,
        )

        payment = BillPayment.objects.get(bill=self.bill)
        linked_transaction = payment.transaction

        initial_balance = get_account_balance_paise(self.account)

        delete_response = self.client.delete(
            f"/api/transactions/{linked_transaction.pk}/",
        )

        self.assertEqual(
            delete_response.status_code,
            status.HTTP_400_BAD_REQUEST,
        )

        linked_transaction.refresh_from_db()
        payment.refresh_from_db()

        self.assertFalse(linked_transaction.is_voided)
        self.assertEqual(linked_transaction.amount_paise, 10000)
        self.assertEqual(payment.amount_paise, 10000)
        self.assertEqual(
            get_account_balance_paise(self.account),
            initial_balance,
        )

    def create_other_user_bill(self):
        return Bill.objects.create(
            user=self.other_user,
            title="Private Bill",
            bill_type="water",
            amount_paise=10000,
            due_date=timezone.localdate() + timedelta(days=5),
        )
