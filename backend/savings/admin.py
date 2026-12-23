from django.contrib import admin
from .models import SavingsGoal, SavingsContribution

admin.site.register(SavingsGoal)
admin.site.register(SavingsContribution)
