
from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    email = models.EmailField(unique=True)
    phone_number = models.CharField(
        max_length=15,
        blank=True
    )
    preferred_currency = models.CharField(
        max_length=3,
        default="INR"
    )
    preferred_language = models.CharField(
        max_length=10,
        default="en"
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.username
