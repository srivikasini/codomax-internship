# CareVault — Personal Health, Prescription Vault & Vitals Companion

**Codomax Internship — Task 5: Mobile App Capstone Project**

CareVault is an offline-first, dual-cloud Flutter mobile and web application unifying **cloud authentication**, a **versioned local health database**, **live REST API health advisories**, **device hardware integrations** (GPS coordinates, Camera prescription scanner overlay, Gallery picker, and system notifications), **custom-painted clinical analytics**, and **production system documentation + Android APK build**.

---

## Project Overview

Built with **Flutter (`3.50.1`)**, **Dart (`3.14.0`)**, and **Material 3**, CareVault empowers users to manage daily medication adherence, track blood pressure and vitals trends, scan and digitize prescriptions, locate nearby emergency clinics with live GPS coordinates, and monitor runtime app performance and error telemetry.

It implements a clean **Repository + Store + Scope** architecture:
- **Firebase Live Mode**: Connects to **Firebase Authentication** and **Cloud Firestore** (`users/{uid}/medications`, `vitals`, `records`, `clinics`) once configured via `flutterfire configure`.
- **Local Cloud Sandbox Mode**: Ships ready to demo immediately out of the box with `SharedPreferences`-backed multi-user authentication and a local per-UID JSON health database (`LocalHealthDatabase`).

---

## Features

- **Authentication & Profile (`AuthScreen`, `ClinicsAccountScreen`)**:
  - Segmented **Sign In** and **Create Account** (with Blood Group & Emergency ICE contact), **Forgot Password** reset, password visibility toggle, input validation, and **Instant Demo Login (Sandbox)**.
- **Clinical Dashboard & Vitals Chart (`DashboardScreen`, `VitalsTrendChart`)**:
  - Hero **Next Scheduled Dose** card with 1-tap **Mark Taken** and **Send Alert** notification trigger.
  - Interactive **Vitals & BP Trend** (`CustomPainter` systolic/diastolic chart), **Log Vital** dialog (`Blood Pressure`, `Heart Rate`, `Blood Glucose`, `SpO₂`) with automatic normal/elevated range badges (`isElevatedAlert`), live **Daily Wellness Advisory** (`http` REST API + JSON Payload viewer), and **Emergency ICE Card**.
- **Medications Schedule CRUD (`MedicationsScreen`)**:
  - Adherence progress bar, slot filters (`Morning`, `Afternoon`, `Evening`, `Night`), **Add Med** dialog, stock decrement on check-off, pause/resume toggle, deletion confirmation, and **Restore Default Schedule**.
- **Health Vault & Camera Scanner Overlay (`RecordsScreen`, `CameraScannerScreen`)**:
  - Search & filter prescriptions, lab reports, imaging, and vaccinations.
  - Custom-painted **Scanner Reticle Overlay** with 3x3 framing grid & flash toggle supporting **Capture Camera** and **Upload Gallery** image digitization.
- **GPS Clinics Directory & Diagnostics Console (`ClinicsAccountScreen`, `DiagnosticsScreen`)**:
  - Live **GPS coordinates** detection, custom clinic/pharmacy CRUD (**Add Clinic** + delete), **Live Frame Timing Profiler** (`FPS`, build/raster `ms`), **Global Error Boundary** (`Simulate Error`), and **State & Sync Action Log**.

---

## Technologies Used

- **Framework & UI**: Flutter `3.50.1`, Dart `3.14.0`, Material 3 (`material_ui: ^1.11.1`)
- **Cloud Auth & Sync**: `firebase_core: ^5.2.0`, `firebase_auth: ^7.1.0`, `cloud_firestore: ^7.2.0` + [`firestore.rules`](./firestore.rules)
- **Local Database & Persistence**: `shared_preferences: ^2.5.6` (`LocalHealthDatabase` + `SandboxCloudRepository`)
- **Networking**: `http: ^1.6.0` (REST advisory fetch + `http/testing.dart` `MockClient` tests)
- **Hardware & Telemetry**: `dart:js_interop` (Web Geolocation, Camera/Gallery `<input capture>`, Web Notifications), Android/iOS manifests, `SchedulerBinding` frame profiler, and global error boundary
- **Testing & Linting**: `flutter_test`, `flutter_lints: ^6.0.0`

---

## Documentation & Schemas

- **System Models, ER Diagram & UI Wireframes**: [`docs/SYSTEM_MODELS_AND_WIREFRAMES.md`](./docs/SYSTEM_MODELS_AND_WIREFRAMES.md)
- **Architecture, Offline Sync & Firebase Backend Setup**: [`docs/ARCHITECTURE_AND_BACKEND.md`](./docs/ARCHITECTURE_AND_BACKEND.md)
- **Video Demo Walkthrough Script**: [`docs/VIDEO_DEMO_SCRIPT.md`](./docs/VIDEO_DEMO_SCRIPT.md)
- **Firestore Security Validation Rules**: [`firestore.rules`](./firestore.rules)

---

## How to Run, Test & Build (Web Demo + Android APK)

### 1. Analyze & Run Automated Tests
```powershell
cd C:\src\codomax-internship\Task-5-CareVault
flutter pub get
flutter analyze
flutter test
```

### 2. Run Live Web Demo Locally
```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8105 --dart-define=APP_ENV=prod
```
Open **`http://127.0.0.1:8105`** in Chrome.

### 3. Build Web Bundle & Android Test APK
```powershell
flutter build web --release --dart-define=APP_ENV=prod
flutter build apk --release --dart-define=APP_ENV=prod
```
The compiled Android APK is output to:
`build/app/outputs/flutter-apk/app-release.apk`
