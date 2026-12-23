
from django.contrib.auth import get_user_model
from django.urls import reverse

from rest_framework import status
from rest_framework.test import APITestCase

from audit.models import AuditLog
from audit.services import create_audit_log, get_model_snapshot


User = get_user_model()


class AuditLogAPITests(APITestCase):

    def setUp(self):
        self.user1 = User.objects.create_user(
            username="audit_user_one",
            email="audit1@example.com",
            password="TestPassword123!",
        )

        self.user2 = User.objects.create_user(
            username="audit_user_two",
            email="audit2@example.com",
            password="TestPassword123!",
        )

        self.url = reverse("audit-log-list")

    def get_results(self, response):
        """
        Support both paginated and unpaginated API responses.
        """

        if isinstance(response.data, list):
            return response.data

        return response.data.get("results", [])

    def test_user_can_only_see_own_audit_logs(self):
        own_log = AuditLog.objects.create(
            user=self.user1,
            action="create",
            model_name="accounts.Account",
            object_id="101",
        )

        AuditLog.objects.create(
            user=self.user2,
            action="create",
            model_name="accounts.Account",
            object_id="202",
        )

        self.client.force_authenticate(user=self.user1)

        response = self.client.get(self.url)

        self.assertEqual(
            response.status_code,
            status.HTTP_200_OK,
        )

        results = self.get_results(response)

        returned_ids = [
            item["id"] for item in results
        ]

        self.assertIn(own_log.id, returned_ids)
        self.assertEqual(len(returned_ids), 1)

    def test_action_filter(self):
        AuditLog.objects.create(
            user=self.user1,
            action="create",
            model_name="accounts.Account",
        )

        AuditLog.objects.create(
            user=self.user1,
            action="update",
            model_name="accounts.Account",
        )

        self.client.force_authenticate(user=self.user1)

        response = self.client.get(
            self.url,
            {"action": "create"},
        )

        self.assertEqual(
            response.status_code,
            status.HTTP_200_OK,
        )

        results = self.get_results(response)

        self.assertEqual(len(results), 1)
        self.assertEqual(results[0]["action"], "create")

    def test_unauthenticated_user_cannot_access_audit(self):
        response = self.client.get(self.url)

        self.assertEqual(
            response.status_code,
            status.HTTP_401_UNAUTHORIZED,
        )

    def test_audit_api_is_read_only(self):
        self.client.force_authenticate(user=self.user1)

        response = self.client.post(
            self.url,
            {"action": "create"},
            format="json",
        )

        self.assertEqual(
            response.status_code,
            status.HTTP_405_METHOD_NOT_ALLOWED,
        )

    def test_snapshot_excludes_password(self):
        snapshot = get_model_snapshot(self.user1)

        self.assertIn("username", snapshot)
        self.assertNotIn("password", snapshot)

    def test_audit_service_creates_snapshot(self):
        log = create_audit_log(
            user=self.user1,
            action="create",
            instance=self.user1,
            description="User audit test",
        )

        self.assertIsNotNone(log.pk)
        self.assertIsNotNone(log.after_data)

        self.assertEqual(
            log.after_data["username"],
            self.user1.username,
        )

        self.assertNotIn("password", log.after_data)
