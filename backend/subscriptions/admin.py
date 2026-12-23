from django.contrib import admin
from .models import Subscription, SubscriptionPayment

admin.site.register(Subscription)
admin.site.register(SubscriptionPayment)
