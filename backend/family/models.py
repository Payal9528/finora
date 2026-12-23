
from django.conf import settings
from django.db import models


class FamilyGroup(models.Model):

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="owned_families"
    )

    name = models.CharField(max_length=150)

    description = models.TextField(blank=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.name


class FamilyMember(models.Model):

    MEMBER_ROLES = [
        ("admin", "Admin"),
        ("member", "Member"),
        ("viewer", "Viewer"),
    ]

    INVITATION_STATUS = [
        ("pending", "Pending"),
        ("accepted", "Accepted"),
        ("rejected", "Rejected"),
    ]

    family = models.ForeignKey(
        FamilyGroup,
        on_delete=models.CASCADE,
        related_name="members"
    )

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="family_memberships"
    )

    role = models.CharField(
        max_length=10,
        choices=MEMBER_ROLES,
        default="member"
    )

    invitation_status = models.CharField(
        max_length=10,
        choices=INVITATION_STATUS,
        default="pending"
    )

    joined_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["family", "user"],
                name="unique_family_member"
            )
        ]

    def __str__(self):
        return f"{self.user.username} - {self.family.name}"
