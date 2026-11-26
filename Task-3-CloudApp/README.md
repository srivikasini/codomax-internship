# CloudPulse — REST API & Firebase Cloud App

A Flutter mobile and web application combining **live REST API consumption** (`http`), **Firebase Authentication**, **Cloud Firestore storage models**, and **security validation schemas**.

---

## Features

- **User Registration & Authentication (`AuthController`)**:
  - Email/password Sign In, Account Registration, Password Reset, and Sign Out
  - Dual backend architecture: connects automatically to **Firebase Auth & Cloud Firestore** once configured via `flutterfire configure`, and runs cleanly in **Local Cloud Sandbox** mode out of the box
- **Live REST API Hub (`RestApiService`)**:
  - Fetches live **Tech Headlines** (Hacker News JSON API) and **INR Exchange Rates** (`open.er-api.com`)
  - Includes HTTP status & timeout error handling, search, and a **JSON Payload** inspector dialog
- **Cloud Notes (`users/{uid}/notes`)**:
  - Real-time synced notes with tags (`Tech`, `Work`, `Personal`, `Idea`), pinning, search, and confirmation-protected deletion
- **Cloud Bookmarks (`users/{uid}/bookmarks`)**:
  - 1-tap bookmarking of REST API stories into user-scoped cloud storage
- **Security & Documentation**:
  - Complete [`firestore.rules`](./firestore.rules) with owner isolation and field validation
  - Detailed schema & setup guide in [`docs/FIREBASE_SCHEMA.md`](./docs/FIREBASE_SCHEMA.md)

---

## Project Structure

```text
Task-3-CloudApp/
├── docs/
│   └── FIREBASE_SCHEMA.md
├── firestore.rules
├── lib/
│   ├── main.dart
│   ├── firebase_options.dart
│   ├── app/
│   │   ├── cloudpulse_app.dart
│   │   └── theme.dart
│   ├── controllers/
│   │   ├── app_scope.dart
│   │   ├── auth_controller.dart
│   │   └── cloud_controller.dart
│   ├── models/
│   │   ├── api_models.dart
│   │   └── cloud_models.dart
│   ├── screens/
│   │   ├── account_screen.dart
│   │   ├── auth_screen.dart
│   │   ├── bookmarks_screen.dart
│   │   ├── feed_screen.dart
│   │   ├── main_shell.dart
│   │   ├── note_editor_screen.dart
│   │   └── notes_screen.dart
│   ├── services/
│   │   ├── cloud_repository.dart
│   │   ├── firebase_bootstrap.dart
│   │   ├── firebase_cloud_repository.dart
│   │   ├── rest_api_service.dart
│   │   └── sandbox_cloud_repository.dart
│   └── widgets/
│       └── ui_helpers.dart
└── test/
    ├── cloud_services_test.dart
    └── widget_test.dart
```

---

## Run & Test

```powershell
cd C:\src\codomax-internship\Task-3-CloudApp
flutter pub get
flutter analyze
flutter test
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8097
```
