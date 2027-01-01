# FINORA

FINORA is a cross-platform personal finance application for tracking accounts, transactions, and recurring bills. It combines a Flutter client with a Django REST API and JWT authentication.

[![Finora CI](https://github.com/pandeydeshraj4-source/finora/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/pandeydeshraj4-source/finora/actions)

> **Note:** This repository is a fork of `Payal9528/finora`. CI status and clone instructions below target `pandeydeshraj4-source/finora` on the `main` branch.

## Features

- Secure registration, login, profile, and JWT token refresh
- Bank and UPI account management
- Account archiving and balance adjustments
- Income, expense, and transfer ledger entries
- Bill tracking and payment history
- Account, ledger, and bills views in a responsive Flutter interface
- English and Hindi locale support
- Light and dark Material 3 themes
- Django admin dashboard
- Audit logging and notification-related backend modules

## Tech Stack

| Layer | Technology |
| --- | --- |
| Mobile and desktop client | Flutter, Dart, Riverpod, GoRouter, Dio |
| Backend API | Python, Django 6, Django REST Framework |
| Authentication | Django REST Framework Simple JWT |
| Database | SQLite |
| UI | Material 3 |
| CI | GitHub Actions |

## Repository Structure

```text
finora/
├── backend/
│   ├── accounts/       # Account balances and adjustments
│   ├── audit/          # Audit records
│   ├── bills/          # Bills and bill payments
│   ├── config/         # Django settings and URL configuration
│   ├── ledger/         # Ledger services
│   ├── transactions/   # Transactions and transfers
│   ├── users/          # Authentication and user profiles
│   └── manage.py
├── finora_app/
│   ├── assets/         # Images and branding assets
│   └── lib/
│       ├── app/        # App configuration and navigation
│       ├── core/       # API client and shared infrastructure
│       └── features/   # Feature-specific screens and providers
└── .github/workflows/  # Continuous integration
  
