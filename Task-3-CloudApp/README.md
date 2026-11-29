# CloudPulse — REST API & Firebase Cloud App

**Codomax Internship — Task 3: REST APIs & Firebase Cloud Integration**

CloudPulse is a responsive Flutter mobile and web application combining **live JSON REST API consumption** (`http`), **Firebase Authentication** (Registration, Sign In, Password Reset, Profile, Sign Out), **Cloud Firestore storage models**, and **security validation schemas**.

---

## Project Overview

CloudPulse integrates two real-time public REST APIs (Tech Headlines and INR Exchange Rates) with user-scoped cloud collections (`users/{uid}/notes` and `users/{uid}/bookmarks`).

It ships with a dual-backend architecture (`CloudRepository`):
- **Firebase Live Mode**: Connects automatically to **Firebase Authentication** and **Cloud Firestore** as soon as your project's `lib/firebase_options.dart` is configured.
- **Local Cloud Sandbox Mode**: Persists per-UID user accounts, notes, and bookmarks locally via `SharedPreferences` out of the box so the full app can be tested before connecting Firebase keys.

---

## Features

- **User Registration & Authentication (`AuthController`)**:
  - Segmented **Sign In** and **Create Account** flows, **Forgot Password** reset dialog, password visibility toggle, input validation, friendly auth error messages, and Sign Out.
- **Live REST API Hub (`RestApiService`)**:
  - Fetches top stories from the **Hacker News JSON REST API** and live **INR conversion rates** (`₹1,000` to `USD`, `EUR`, `GBP`, `AED`, `SGD`, `JPY`) from **ExchangeRate API**.
  - Includes HTTP status & timeout error handling, real-time search, pull/click refresh, **Copy Link**, 1-tap **Bookmark to Cloud**, and a **JSON Payload** inspector modal.
- **Cloud Notes (`users/{uid}/notes/{noteId}`)**:
  - Real-time synced personal notes with tags (`Tech`, `Work`, `Personal`, `Idea`), pin-to-top sorting, search, tag chips, add/edit editor, and confirmation-protected deletion.
- **Cloud Bookmarks (`users/{uid}/bookmarks/{bookmarkId}`)**:
  - User-scoped saved articles from the Live REST API feed with URL copy and removal confirmation.
- **Account, Security Rules & Schema Documentation**:
  - Displays UID, email, active backend mode badge (**Firebase Live** vs **Local Sandbox**), and Firestore collection paths on the **Account** tab.
  - Complete [`firestore.rules`](./firestore.rules) enforcing owner-only UID access and strict field/type/length validation, documented in [`docs/FIREBASE_SCHEMA.md`](./docs/FIREBASE_SCHEMA.md).

---

## Technologies Used

- **Framework**: Flutter `3.50.1` (Material 3 via `material_ui: ^1.11.1`)
- **Language**: Dart `3.14.0`
- **REST & Networking**: `http: ^1.6.0` (with `http/testing.dart` `MockClient` in unit/widget tests)
- **Firebase Cloud Backend**: `firebase_core: ^5.2.0`, `firebase_auth: ^7.1.0`, `cloud_firestore: ^7.2.0`
- **Sandbox Persistence**: `shared_preferences: ^2.5.6`
- **Testing & Linting**: `flutter_test`, `flutter_lints: ^6.0.0`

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
├── test/
│   ├── cloud_services_test.dart
│   └── widget_test.dart
├── web/
│   ├── index.html
│   └── manifest.json
├── pubspec.yaml
└── README.md
```

---

## How to Run & Test

### 1. Install Dependencies
```powershell
cd C:\src\codomax-internship\Task-3-CloudApp
flutter pub get
```

### 2. Run Static Analysis & Automated Tests (`4` tests passing)
```powershell
flutter analyze
flutter test
```

### 3. Connect Your Firebase Project (Optional — For Live Cloud Sync)
See [`docs/FIREBASE_SCHEMA.md`](./docs/FIREBASE_SCHEMA.md) for full setup instructions (`Email/Password` Auth, Cloud Firestore database, `firestore.rules`, and `lib/firebase_options.dart`).

### 4. Run in Chrome
```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8097
```
Open **`http://127.0.0.1:8097`** in Chrome.

---

## Detailed Demo Walkthrough

Follow these steps to demonstrate CloudPulse end-to-end:

1. **User Registration & Auth Validation**:
   - On the Auth screen, switch to **Create Account** and submit empty fields to show name, email, and password validation.
   - Register a new user (e.g., `Srivikasini`, `you@example.com`, password `6+` chars) → logs directly into the authenticated shell.
2. **Live REST API Hub & JSON Payload Inspection (`Live API` Tab)**:
   - Show the live **INR Conversion (`₹1,000`)** banner (`USD`, `EUR`, `GBP`, `AED`, `SGD`, `JPY`) and the **Hacker News Tech Stories** list fetched via `http`.
   - Click **JSON Payload** on any story to display the raw parsed JSON object returned by the REST API.
   - Type a keyword in the search box to filter live stories, and tap the **Bookmark** icon on 1–2 stories to save them.
3. **Cloud Bookmarks (`Bookmarks` Tab)**:
   - Open the **Bookmarks** tab to show saved REST API stories stored under `users/{uid}/bookmarks`, test **Copy Link**, and remove an item with confirmation.
4. **Cloud Notes CRUD (`Notes` Tab)**:
   - Tap **New Note** → create a note titled `"Firestore Security Review"`, pick tag **Tech**, enable **Pin note to top**, and click **Save to Cloud**.
   - Edit the note, filter by tag chips (`Tech`, `Work`, `Personal`, `Idea`), search by keyword, and test confirmation-protected deletion.
5. **Account, Schema & Session Persistence (`Account` Tab)**:
   - Open **Account** to show user profile (`displayName`, `email`, `UID`), backend status badge (**Firebase Live** or **Local Sandbox**), and synced document counts across `users/{uid}/notes/{noteId}` and `users/{uid}/bookmarks/{id}`.
   - Refresh Chrome (`F5`) to confirm the authenticated session and data persist, then test **Sign Out** and **Sign In** again.
