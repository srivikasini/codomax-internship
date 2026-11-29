# Codomax Internship

A structured portfolio of three Flutter & Dart mobile/web applications built during the **Codomax Internship**, covering UI/Navigation, Local State & Database Logic, and REST APIs + Firebase Cloud Architecture.

---

## Projects Overview

| Task | Application | Focus Area | Technologies | Port | Folder |
|---|---|---|---|---|---|
| **Task 1** | **TaskFlow** | UI Development, Multi-Screen Navigation & Local Alarms | Flutter `3.50.1`, Dart `3.14.0`, Material 3, `shared_preferences`, Web Audio/Notification APIs | `8095` | [`Task-1-TaskFlow/`](./Task-1-TaskFlow) |
| **Task 2** | **SpendFlow** | App Logic, INR Formatting, Analytics & Local JSON Database | Flutter `3.50.1`, Dart `3.14.0`, Material 3, `shared_preferences`, `CustomPainter` Charts | `8096` | [`Task-2-ExpenseTracker/`](./Task-2-ExpenseTracker) |
| **Task 3** | **CloudPulse** | REST APIs, JSON Parsing, Firebase Auth & Cloud Firestore | Flutter `3.50.1`, Dart `3.14.0`, `http`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `shared_preferences` | `8097` | [`Task-3-CloudApp/`](./Task-3-CloudApp) |

---

## Prerequisites

- **Flutter SDK**: `3.50.1` (or compatible)
- **Dart SDK**: `3.14.0` (or compatible)
- **Google Chrome** (for Web preview) or Windows/Android toolchain

---

## Quick Start (Run Any Project)

Run each project on a **fixed port** so browser `localStorage` stays tied to a consistent origin across refreshes and restarts:

```powershell
# Task 1 — TaskFlow (http://127.0.0.1:8095)
cd C:\src\codomax-internship\Task-1-TaskFlow
flutter pub get
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8095

# Task 2 — SpendFlow (http://127.0.0.1:8096)
cd C:\src\codomax-internship\Task-2-ExpenseTracker
flutter pub get
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8096

# Task 3 — CloudPulse (http://127.0.0.1:8097)
cd C:\src\codomax-internship\Task-3-CloudApp
flutter pub get
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8097
```

---

## Detailed Guides & Demo Walkthroughs

Each project folder contains its own full documentation covering features, architecture, tests, and a step-by-step live demo script:

- **Task 1 (`TaskFlow`)**: [`Task-1-TaskFlow/README.md`](./Task-1-TaskFlow/README.md)
- **Task 2 (`SpendFlow`)**: [`Task-2-ExpenseTracker/README.md`](./Task-2-ExpenseTracker/README.md)
- **Task 3 (`CloudPulse`)**: [`Task-3-CloudApp/README.md`](./Task-3-CloudApp/README.md) & [`Task-3-CloudApp/docs/FIREBASE_SCHEMA.md`](./Task-3-CloudApp/docs/FIREBASE_SCHEMA.md)
