# TaskFlow — Mobile & Web To-Do Application

**Codomax Internship — Task 1: UI Development & Navigation**

TaskFlow is a responsive Flutter productivity and to-do application designed for managing daily tasks across **Personal**, **Study**, and **Work** categories with multi-screen navigation, scheduled task alarms, live search & filtering, strict input validation, and reliable local persistence.

---

## Project Overview

TaskFlow helps users organize daily goals with an overview dashboard, real-time completion progress tracking, independent category and status filters, detailed task views, scheduled reminders, and persistent local storage across browser refreshes and app restarts.

The interface adapts automatically between mobile screens (`NavigationBar` + `FloatingActionButton`) and wide desktop/web screens (`NavigationRail`).

---

## Features

- **5-Screen Responsive Navigation (`MainShell`)**:
  1. **Dashboard** — Brand header, gradient daily progress banner, interactive metric cards (`Total`, `Completed`, `Pending`), category breakdown tiles, inline Quick Add form (with optional alarm), and recent tasks preview.
  2. **My Tasks** — Real-time search bar, separate **Status** segmented filter (`All`, `Pending`, `Completed`), **Category** chips (`All`, `Personal`, `Study`, `Work`), and clear-filters action.
  3. **Add / Edit Task** — Validated form with title (`100` chars max), notes (`300` chars max), category selector chips, **Alarm & Reminder** presets (`+15 min`, `+1 hour`, `Tonight 8 PM`, `Tomorrow 9 AM`, or custom Date & Time picker), and completion toggle in edit mode.
  4. **Task Details** — Complete view of title, notes, category & status badges, scheduled alarm (`Snooze 10 min`, `Email Reminder`), created/updated timestamps, toggle/reopen button, Edit shortcut, and confirmation-protected Delete.
  5. **Settings & About** — Alarm sound chime toggle, Browser Notification permission & **Test Alarm** trigger, saved reminder email (`mailto:` drafts), local storage summary, **Copy Checklist**, and **Clear Done**.
- **Scheduled Alarms & Alerts**:
  - In-app **Task Reminder Alarm** dialog with **Mark Done**, **Snooze 10m**, **Send Email Reminder**, and **Dismiss**.
  - Web Audio API chime and Chrome desktop notification support (`dart:js_interop` with non-web fallback stub).
- **Data Persistence & Validation**:
  - Local persistence via `SharedPreferences` (`taskflow_tasks`, `taskflow_settings`), backward-compatible with legacy task JSON, protected by a sequential save queue and duplicate-load guard.
  - Empty, whitespace-only, max-length, and case-insensitive duplicate title validation.

---

## Technologies Used

- **Framework**: Flutter `3.50.1` (Material 3 via `material_ui: ^1.11.1` / `^1.1.0`)
- **Language**: Dart `3.14.0`
- **Local Storage**: `shared_preferences: ^2.5.6`
- **Web Alerts & Audio**: Built-in `dart:js_interop` (Web Notifications API + Web Audio API)
- **Testing & Linting**: `flutter_test`, `flutter_lints: ^6.0.0`

---

## Project Structure

```text
Task-1-TaskFlow/
├── docs/
│   └── SUBMISSION_REPORT.md
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── taskflow_app.dart
│   │   └── theme.dart
│   ├── controllers/
│   │   ├── task_controller.dart
│   │   └── task_scope.dart
│   ├── models/
│   │   └── task_item.dart
│   ├── screens/
│   │   ├── add_edit_task_screen.dart
│   │   ├── dashboard_screen.dart
│   │   ├── main_shell.dart
│   │   ├── my_tasks_screen.dart
│   │   ├── settings_about_screen.dart
│   │   └── task_details_screen.dart
│   ├── services/
│   │   ├── reminder_platform.dart
│   │   ├── reminder_platform_stub.dart
│   │   ├── reminder_platform_web.dart
│   │   └── task_storage_service.dart
│   ├── utils/
│   │   └── date_formatters.dart
│   └── widgets/
│       ├── alarm_alert_dialog.dart
│       ├── brand_header.dart
│       ├── category_badge.dart
│       ├── confirm_delete_dialog.dart
│       ├── empty_state_card.dart
│       ├── feedback_banner.dart
│       ├── progress_banner.dart
│       ├── stat_card.dart
│       └── task_card.dart
├── test/
│   ├── task_controller_test.dart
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
cd C:\src\codomax-internship\Task-1-TaskFlow
flutter pub get
```

### 2. Run Static Analysis & Automated Tests (`9` tests passing)
```powershell
flutter analyze
flutter test
```

### 3. Run in Chrome (Fixed Origin for Local Storage Persistence)
```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8095
```
Open **`http://127.0.0.1:8095`** in Chrome.

### 4. Other Targets
```powershell
flutter build web
flutter run -d chrome
```

---

## Detailed Demo Walkthrough

Follow these steps to demonstrate every TaskFlow capability:

1. **Dashboard & Validation**:
   - Click **Add** with an empty field → show the inline validation message (`Task title cannot be empty.`).
   - Add `"Review Flutter navigation"` under **Study** via Quick Add → show `Total: 1`, `Pending: 1`, and `0% completed` update immediately.
2. **Add Task with Notes & Alarm**:
   - Click **New Task** → enter `"Team standup notes"`, select **Work**, add notes, pick **`+15 min`** (or a custom time 1 minute ahead), and click **Create Task**.
3. **My Tasks, Search & Dual Filters**:
   - Switch to the **My Tasks** tab.
   - Toggle the Status control (**All** → **Pending** → **Completed**) and Category chips (**Personal**, **Study**, **Work**).
   - Type `"standup"` in the search bar to filter in real time.
4. **Task Details, Complete, Reopen & Edit**:
   - Tap a task card to open **Task Details** → show created/updated timestamps and scheduled alarm.
   - Click **Mark as Completed** (Dashboard progress updates to `50%` or `100%`), then click **Reopen as Pending**.
   - Click **Edit Task**, update the title, and click **Save Changes**.
5. **Alarm Alert & Settings Utilities**:
   - Open **Settings**, enter an optional email, click **Save Email**, and click **Test Alarm** to demonstrate the chime, browser notification, and **Task Reminder Alarm** modal (`Snooze 10m` / `Mark Done` / `Dismiss`).
   - Click **Copy Checklist** to copy a formatted markdown checklist.
6. **Delete Confirmation & Browser Persistence**:
   - Delete one task and confirm the **Delete Task** modal dialog.
   - Press **`F5`** to refresh Chrome — verify remaining tasks, completion state, and alarms reload automatically from `localStorage`.
