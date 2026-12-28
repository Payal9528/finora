FINORA
FINORA is a cross-platform personal finance application for tracking accounts, transactions, and recurring bills. It combines a Flutter client with a Django REST API and JWT authentication.

![Finora CI](https://github.com/Payal9528/finora/actions/workflows/ci.yml/badge.svg)

Features
Secure registration, login, profile, and JWT token refresh
Bank and UPI account management
Account archiving and balance adjustments
Income, expense, and transfer ledger entries
Bill tracking and payment history
Account, ledger, and bills views in a responsive Flutter interface
English and Hindi locale support
Light and dark Material 3 themes
Django admin dashboard
Audit logging and notification-related backend modules
Tech Stack
Layer	Technology
Mobile and desktop client	Flutter, Dart, Riverpod, GoRouter, Dio
Backend API	Python, Django 6, Django REST Framework
Authentication	Django REST Framework Simple JWT
Database	SQLite
UI	Material 3
CI	GitHub Actions
Repository Structure
Text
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
Prerequisites
Python 3.12 or newer
Flutter SDK with Dart 3.14 or newer
Git
Verify the local tools:

bash
python --version
flutter --version
Backend Setup
Clone the repository and enter the project directory:

bash
git clone https://github.com/Payal9528/finora.git
cd finora
Create and activate a Python virtual environment:

bash
cd backend
python -m venv .venv

# Linux/macOS
source .venv/bin/activate

# Windows PowerShell
# .venv\Scripts\Activate.ps1
Install dependencies:

bash
python -m pip install --upgrade pip
pip install -r requirements.txt
Configure the required environment variables:

bash
export DJANGO_SECRET_KEY="replace-with-a-long-random-secret"
export DJANGO_DEBUG="True"
export DJANGO_ALLOWED_HOSTS="127.0.0.1,localhost"
For a PowerShell terminal:

PowerShell
$env:DJANGO_SECRET_KEY="replace-with-a-long-random-secret"
$env:DJANGO_DEBUG="True"
$env:DJANGO_ALLOWED_HOSTS="127.0.0.1,localhost"
Apply database migrations and start the API:

bash
python manage.py migrate
python manage.py runserver
The API will be available at http://127.0.0.1:8000/.

Optional Django Admin
Create an administrator account to access http://127.0.0.1:8000/admin/:

bash
python manage.py createsuperuser
Flutter Setup
From the repository root:

bash
cd finora_app
flutter pub get
flutter run
The client uses these API endpoints by default:

Android emulator: http://10.0.2.2:8000/api
Web, iOS, macOS, Windows, and Linux: http://127.0.0.1:8000/api
To override the API base URL:

bash
flutter run --dart-define=FINORA_API_BASE_URL=http://127.0.0.1:8000/api
Example for an Android device on the same network:

bash
flutter run --dart-define=FINORA_API_BASE_URL=http://YOUR_LOCAL_IP:8000/api
The Django development server must be reachable from the selected device or emulator.

API Overview
All protected endpoints require:

Text
Authorization: Bearer <access_token>
Endpoint	Purpose
POST /api/auth/register/	Register a user
POST /api/auth/login/	Obtain access and refresh tokens
POST /api/auth/token/refresh/	Refresh an access token
GET /api/auth/me/	Retrieve the authenticated user
POST /api/auth/forgot-password/	Request a password reset
GET/POST /api/accounts/	List or create accounts
GET/PATCH/DELETE /api/accounts/{id}/	Manage an account
POST /api/accounts/{id}/archive/	Archive an account
POST /api/accounts/{id}/restore/	Restore an account
GET/POST /api/accounts/{id}/adjustments/	View or create balance adjustments
GET/POST /api/transactions/	List or create transactions
GET/PATCH/DELETE /api/transactions/{id}/	Manage a transaction
GET/POST /api/transactions/transfers/	List or create transfers
GET/POST /api/bills/	List or create bills
GET/PATCH/DELETE /api/bills/{id}/	Manage a bill
GET/POST /api/bills/{bill_id}/payments/	View or record bill payments
Testing
Run the Django test suite:

bash
cd backend
python manage.py test
Run Django system checks:

bash
python manage.py check
Run Flutter analysis and tests:

bash
cd finora_app
flutter analyze
flutter test
Production Notes
Before deploying:

Set DJANGO_DEBUG=False.
Use a strong, unique DJANGO_SECRET_KEY.
Restrict DJANGO_ALLOWED_HOSTS to production domains.
Replace SQLite with a production database if the deployment requires concurrent writes or managed hosting.
Configure HTTPS and a production static-file strategy.
Add the deployed web origin to CORS_ALLOWED_ORIGINS when serving the Flutter web client.
Configure the production email provider variables used in backend/config/settings.py.
Override FINORA_API_BASE_URL with the deployed HTTPS API URL.
Contributing
Create a feature branch from main.
Make focused changes with relevant tests.
Run Django checks and Flutter analysis before opening a pull request.
Open a pull request describing the behavior change and verification performed.
License
No license has been specified for this repository. Add a license file before using FINORA in commercial or redistributed projects.
