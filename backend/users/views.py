
from django.contrib.auth.forms import PasswordResetForm

from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework.views import APIView
from rest_framework.throttling import AnonRateThrottle

from .serializers import (
    UserRegistrationSerializer,
    UserProfileSerializer,
    ForgotPasswordSerializer,
)


class UserRegistrationView(generics.CreateAPIView):
    serializer_class = UserRegistrationSerializer
    permission_classes = [permissions.AllowAny]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        user = serializer.save()

        return Response(
            {
                "success": True,
                "message": "FINORA account created successfully.",
                "user": {
                    "id": user.id,
                    "username": user.username,
                    "email": user.email,
                    "phone_number": user.phone_number,
                    "preferred_currency": user.preferred_currency,
                    "preferred_language": user.preferred_language,
                },
            },
            status=status.HTTP_201_CREATED,
        )


class UserProfileView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        serializer = UserProfileSerializer(request.user)

        return Response({
            "success": True,
            "user": serializer.data
        })

    def patch(self, request):
        serializer = UserProfileSerializer(
            request.user,
            data=request.data,
            partial=True
        )

        serializer.is_valid(raise_exception=True)
        serializer.save()

        return Response({
            "success": True,
            "message": "Profile updated successfully.",
            "user": serializer.data
        })


class ForgotPasswordView(APIView):
    permission_classes = [permissions.AllowAny]
    throttle_classes = [AnonRateThrottle]

    def post(self, request):
        serializer = ForgotPasswordSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        form = PasswordResetForm(
            data={
                "email": serializer.validated_data["email"]
            }
        )

        if form.is_valid():
            form.save(
                use_https=False,
                from_email=None,
                email_template_name="registration/password_reset_email.html",
                subject_template_name="registration/password_reset_subject.txt",
                request=request,
            )

        return Response({
            "success": True,
            "message": (
                "If an account exists with this email, "
                "password reset instructions will be sent."
            )
        }, status=status.HTTP_200_OK)
