# Foodel

Foodel is a food-ordering application built as a learning project. It brings together a **Flutter mobile app** and a **Frappe Framework backend**. The mobile app communicates with the backend through HTTP APIs, while the backend manages restaurant data, customer authentication, cart operations and payment-related records.

The project is split into two parts so that the mobile interface and server-side logic can be developed and run independently.

## What the project includes

### Flutter mobile application

The Flutter frontend currently contains the following flows and integrations:

- Customer sign-in using a mobile number and OTP verification.
- OAuth-style authorization flow with PKCE support.
- Restaurant discovery using the device's location.
- Restaurant menu browsing.
- Cart management, including adding, reducing and removing items.
- Payment flow integrated with Razorpay.
- Secure local storage for authentication tokens.
- HTTP communication through Dio, with an authentication interceptor.
- Navigation handled with `go_router` and state management using Riverpod.

### Frappe backend

The custom Frappe app is named `food_delivery`. Its DocTypes and API modules support:

- Foodel customers and OTP-related fields.
- Restaurants and their menu items.
- User carts and cart items.
- Payment requests and Razorpay webhook-secret configuration.
- API endpoints for authentication, restaurant data, cart operations and payments.
- Restaurant distance calculation through an OSRM routing service.

> **Project status:** This repository contains the application code, not a hosted backend or production credentials. You must configure your own Frappe site, Razorpay account and supporting services before running the complete application.

## Technology stack

| Area | Technology |
|---|---|
| Mobile frontend | Flutter, Dart |
| HTTP client | Dio |
| State management | Riverpod |
| Navigation | go_router |
| Local secure storage | flutter_secure_storage |
| Backend framework | Frappe Framework v16 |
| Backend language | Python |
| Database | MariaDB (managed by the Frappe/Bench setup) |
| Payment gateway | Razorpay |
| Distance calculation | OSRM |

## Repository structure

```text
Foodel/
├── Flutter_frontend/
│   ├── android/
│   ├── lib/
│   │   ├── auth/
│   │   ├── cart/
│   │   ├── config/
│   │   ├── dio/
│   │   ├── location/
│   │   ├── login/
│   │   ├── razorpay/
│   │   ├── restaurant/
│   │   └── ...
│   └── pubspec.yaml
│
├── Frappe_Backend/
│   └── food_delivery/
│       ├── food_delivery/
│       │   ├── food_delivery/
│       │   │   ├── api/
│       │   │   └── doctype/
│       │   └── hooks.py
│       └── pyproject.toml
│
├── .gitignore
└── README.md
```

## Prerequisites

Install the following before setting up the project.

### 1. Git

Git is required to clone the repository.

Check the installation:

```bash
git --version
```

### 2. Flutter SDK and Dart

The frontend's `pubspec.yaml` specifies Dart SDK `^3.13.4`. Install a Flutter SDK release that bundles a compatible Dart SDK.

Check your installation:

```bash
flutter --version
dart --version
flutter doctor -v
```

Resolve the issues reported by `flutter doctor` for the platform you intend to run on.

### 3. Android development tools

For Android testing, install:

- Android Studio.
- Android SDK and platform tools.
- Android SDK command-line tools.
- A configured Android emulator, or a physical Android device with USB debugging enabled.
- Java 17 or a compatible JDK for the Android build configuration.

Accept Android SDK licences:

```bash
flutter doctor --android-licenses
```

Then check:

```bash
flutter devices
```

### 4. Frappe / Bench backend environment

The backend is a custom Frappe app intended for **Frappe Framework v16**. Set up a working Bench environment and a site before installing the app.

You will need:

- Python `>= 3.14` as declared in the backend `pyproject.toml`.
- Node.js and Yarn versions supported by your chosen Frappe v16 installation.
- MariaDB.
- Redis.
- Frappe Bench CLI.
- A Linux environment supported by Frappe (Ubuntu is a practical choice).

Frappe's installation requirements can change. Follow the official installation guide for the current supported versions:

- [Frappe installation guide](https://frappeframework.com/docs/user/en/installation)
- [Bench documentation](https://github.com/frappe/bench)

Do not assume that installing the Python package alone creates a working Frappe site. Bench, its services and a site are required.

### 5. OSRM

The backend's restaurant-distance code sends requests to:

```text
http://127.0.0.1:5000/table/v1/driving/...
```

Therefore, an OSRM service must be reachable from the machine/container running the Frappe backend at `127.0.0.1:5000`. The service also needs a routable map dataset for the region you want to test.

If OSRM is not running, restaurant distance calculation will fail. Configure OSRM separately using the [OSRM documentation](https://project-osrm.org/docs/v5.24.0/api/).

### 6. Razorpay account

The payment implementation uses Razorpay Orders and verifies Razorpay webhook signatures.

For payment testing, create a Razorpay account and obtain test-mode API credentials. Configure the credentials in the backend's **Razorpay Settings** Single DocType and configure the webhook secret in **Webhook Secret**. Do not commit these values to GitHub.

Razorpay documentation: [https://razorpay.com/docs/](https://razorpay.com/docs/)

## Getting started

The backend and frontend must be configured separately. Start the backend first, then point the Flutter app to it.

## Part A — Set up the Frappe backend

### Step 1: Create or use a Frappe v16 Bench

If you already have a working Frappe v16 Bench, use that environment. Otherwise, install Bench and create a new bench by following the official Frappe installation guide.

For example, after Bench is installed:

```bash
bench init --frappe-branch version-16 frappe-bench
cd frappe-bench
```

Create a site if you do not already have one:

```bash
bench new-site foodel.local
```

The command will ask for the MariaDB root password and a site Administrator password.

### Step 2: Get the Foodel backend app

From the Bench directory, get the backend app from this repository:

```bash
bench get-app <YOUR_REPOSITORY_URL> --branch <YOUR_BRANCH_NAME>
```

Replace the placeholders with the GitHub URL and branch containing the `food_delivery` Frappe app.

If you have already cloned this repository locally, you can use the local app path instead:

```bash
bench get-app /absolute/path/to/Foodel/Frappe_Backend/food_delivery
```

The folder passed to `bench get-app` must be the directory containing `pyproject.toml` and the Frappe app package.

### Step 3: Install the app on your site

From the Bench directory:

```bash
bench --site foodel.local install-app food_delivery
```

If you use a different site name, replace `foodel.local` with that name.

### Step 4: Install backend Python dependencies

The current `pyproject.toml` does not list every third-party package imported by the application. In particular, the backend code imports `requests` and `razorpay`.

From the Bench directory, install them into the Bench Python environment:

```bash
./env/bin/pip install requests razorpay
```

For a reproducible deployment, these dependencies should also be declared in the app's `pyproject.toml` and installed through the project's normal dependency workflow.

### Step 5: Configure the backend

1. Start the Frappe site and open it in a browser.
2. Log in as an Administrator.
3. Confirm that the Foodel DocTypes are available.
4. Configure the Razorpay API key and secret in **Razorpay Settings**.
5. Configure the Razorpay webhook secret in **Webhook Secret**.
6. Start the OSRM service so that it is reachable at `127.0.0.1:5000`.
7. Configure the Razorpay webhook URL in the Razorpay dashboard to point to the backend's `food_delivery.api.payment.webhook` endpoint.

For local development, start Bench with:

```bash
bench start
```

The site is commonly available at `http://foodel.local:8000` when the local host mapping and Bench configuration are set up correctly. Use the actual URL and port shown by your Bench environment.

### Step 6: Check the backend API

The custom API methods are defined in:

```text
food_delivery/food_delivery/api/
├── auth.py
├── cart.py
├── payment.py
└── restaurant.py
```

Frappe whitelisted methods are generally called through the `/api/method/` endpoint. For example, the restaurant method is:

```text
/api/method/food_delivery.api.restaurant.get_restaurant
```

The app's authentication and payment flows require the appropriate session or authorization state. A successful response from a public endpoint does not prove that protected cart or payment operations are configured correctly.

## Part B — Set up the Flutter frontend

### Step 1: Open the frontend directory

```bash
cd Flutter_frontend
```

### Step 2: Install Flutter packages

```bash
flutter pub get
```

### Step 3: Configure the backend base URL

Before running the app, open:

```text
lib/config/app_config.dart
```

The current source contains a private LAN address (`192.168.13.61:8000`) for both staging and production. That address will not work on another developer's machine unless the backend is actually hosted there and reachable from the device.

Change the URL to match your backend:

- **Android emulator:** use `http://10.0.2.2:8000` to reach the host machine's localhost.
- **Physical Android device:** use the development computer's LAN IP address, and ensure both devices can reach each other.
- **Different backend host:** use that host's reachable address.

For example, for an Android emulator with Frappe running on the development computer, set the base URL to:

```dart
return "http://10.0.2.2:8000";
```

Make sure the URL is changed in the environment cases used by your build. The current code assigns the same URL to staging and production; do not use a local development URL as a real production endpoint.

Also note that the backend's OSRM URL is separate from the Flutter API base URL. Changing `AppConfig.baseUrl` does not configure OSRM.

### Step 4: Run the staging app

The Android project defines `staging` and `production` product flavors. Run the staging flavor with:

```bash
flutter run --flavor staging --dart-define=APP_ENV=staging
```

To run on a specific device:

```bash
flutter devices
flutter run -d <DEVICE_ID> --flavor staging --dart-define=APP_ENV=staging
```

### Step 5: Build an APK

For a staging APK:

```bash
flutter build apk --flavor staging --dart-define=APP_ENV=staging
```

The generated APK will be under:

```text
build/app/outputs/flutter-apk/
```

## Running the complete project

Use two terminals.

**Terminal 1 — Frappe backend**

```bash
cd /path/to/frappe-bench
bench start
```

Ensure MariaDB, Redis and the OSRM service are running as required by your setup.

**Terminal 2 — Flutter frontend**

```bash
cd /path/to/Foodel/Flutter_frontend
flutter pub get
flutter run --flavor staging --dart-define=APP_ENV=staging
```

The Flutter app must be able to reach the backend URL configured in `lib/config/app_config.dart`.

## Important configuration and security notes

Please check these items before making the repository public:

1. **Backend URL:** Replace the current private LAN IP in `lib/config/app_config.dart` with a configurable development URL. Avoid publishing an address that is specific to your local network.
2. **Credentials:** Never commit Razorpay secrets, webhook secrets, access tokens, signing keys, keystores or Frappe `site_config.json` files.
3. **OTP delivery:** The current backend code generates an OTP and prints it in the server console. No SMS provider integration is present in the inspected source. Treat this as a development implementation, not a production OTP delivery system.
4. **HTTPS:** The current sample backend URL uses HTTP. Use HTTPS for real deployments and review Android network-security settings before using a non-HTTPS endpoint.
5. **Razorpay:** Use test credentials while developing. Verify webhook configuration and payment status handling before accepting real payments.
6. **OSRM:** The backend currently expects OSRM at `127.0.0.1:5000`; this is a backend-side dependency, not something supplied by Flutter.
7. **Dependencies:** Add all imported third-party Python packages to the backend dependency metadata so a fresh installation is repeatable.

## Troubleshooting

| Problem | What to check |
|---|---|
| `flutter pub get` fails | Check Flutter/Dart SDK compatibility and network access to pub.dev. |
| Flutter cannot connect to Frappe | Check `AppConfig.baseUrl`, device network access, Frappe host binding and firewall rules. |
| Android emulator cannot reach `localhost` | Use `10.0.2.2` for services running on the emulator host. |
| Restaurant distance request fails | Confirm OSRM is running and reachable at `127.0.0.1:5000` from the Frappe backend environment. |
| Payment order creation fails | Check Razorpay test credentials and the backend error log. |
| Payment status does not update | Check the Razorpay webhook URL, webhook secret and delivery logs. |
| Frappe method returns an authorization error | Check the user's login/session and the method's permissions. |
| Android build fails | Run `flutter doctor -v`, check Java/JDK compatibility and accept Android SDK licences. |

## Development checks

From the Flutter frontend directory:

```bash
dart format .
flutter analyze
flutter test
```

From the Frappe Bench directory, run the app tests on your site:

```bash
bench --site foodel.local run-tests --app food_delivery
```

## Contributing

If you want to improve Foodel, create a branch for your change, keep commits focused, and test the affected frontend or backend flow before opening a pull request.

```bash
git switch -c feature/your-change
```

## License

The backend app currently includes an MIT license file. If you intend the entire repository to use MIT, add a repository-root `LICENSE` file and confirm that all included assets and dependencies can be distributed under that license.
