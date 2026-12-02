# CareVault — System Architecture & Backend Setup

## 1. Layered Architecture Overview

```mermaid
flowchart TB
    UI["Presentation Layer\n(AuthScreen, MainShell, Dashboard, Meds, Vault, Scanner, Clinics, Diagnostics)"]
    Scope["CareVaultScope\n(InheritedWidget Dependency Injection)"]
    Store["CareVaultStore\n(ChangeNotifier State + Action Audit Log)"]
    LocalDB["LocalHealthDatabase\n(SharedPreferences Versioned JSON Tables)"]
    CloudRepo["CloudRepository Contract"]
    Firebase["FirebaseCloudRepository\n(FirebaseAuth + Cloud Firestore)"]
    Sandbox["SandboxCloudRepository\n(Offline Auth + Local Backup)"]
    RestApi["HealthTipService\n(HTTP REST Client + Offline Clinical Fallback)"]
    Hardware["HardwarePlatformAdapter\n(GPS, Camera/Gallery, Notifications, Permissions)"]
    Telemetry["PerformanceProfilerService & ErrorTelemetryService\n(SchedulerBinding FPS + Global Error Boundary)"]

    UI --> Scope --> Store
    Store --> LocalDB
    Store --> CloudRepo
    CloudRepo --> Firebase
    CloudRepo --> Sandbox
    Store --> RestApi
    Store --> Hardware
    UI --> Telemetry
    Store --> Telemetry
```

---

## 2. Offline-First & Dual-Cloud Sync Flow

1. **Bootstrap (`initializeCloudBackend`)**:
   - Inspects `DefaultFirebaseOptions.currentPlatform` in `lib/firebase_options.dart`.
   - If valid Firebase credentials are configured, initializes `Firebase.initializeApp(...)` and binds `FirebaseCloudRepository`.
   - Otherwise, binds `SandboxCloudRepository` so the app runs cleanly offline or in test builds with persistent authentication (`carevault_sandbox_accounts_v1`) and local user state.
2. **Local Persistence (`LocalHealthDatabase`)**:
   - Every mutation (`addMedication`, `toggleDoseTaken`, `addVitalReading`, `addMedicalRecord`, `addCustomClinic`) writes immediately to `carevault_local_db_v1_<uid>` before attempting remote Firestore batch sync.
   - Any sync error is captured cleanly inside `ErrorTelemetryService` without blocking offline clinical use.

---

## 3. Firebase Backend Setup & Firestore Security Rules

### Collections Hierarchy
```text
users/
  {uid}/
    (profile doc: displayName, email, bloodGroup, emergencyContact, lastSyncedAt)
    medications/{medId}
    vitals/{vitalId}
    records/{recordId}
    clinics/{clinicId}
```

### Security Rules ([`firestore.rules`](../firestore.rules))
All subcollections validate:
1. Authenticated owner check (`request.auth != null && request.auth.uid == uid`).
2. Strict field type checks (`string`, `number`, `int`, `bool`) and non-empty string length constraints (`name.size() <= 120`, `title.size() <= 160`, `stockCount >= 0`, `primaryValue > 0`).

### Connecting a Live Firebase Project
```powershell
npm install -g firebase-tools
dart pub global activate flutterfire_cli
cd C:\src\codomax-internship\Task-5-CareVault
flutterfire configure --platforms=android,ios,web
firebase deploy --only firestore:rules
```
Enable **Authentication → Sign-in method → Email/Password** and **Cloud Firestore** in the Firebase Console, then rebuild.

---

## 4. Hardware Integration & Performance Profiling

| Integration | Android / Native Config | Web Implementation (`dart:js_interop`) |
|---|---|---|
| **Live GPS Coordinates** | `ACCESS_FINE_LOCATION` & `ACCESS_COARSE_LOCATION` in `AndroidManifest.xml`, `NSLocationWhenInUseUsageDescription` in `Info.plist` | `navigator.geolocation.getCurrentPosition()` |
| **Camera Scanner & Gallery** | `CAMERA` & `READ_MEDIA_IMAGES` in `AndroidManifest.xml`, `NSCameraUsageDescription` & `NSPhotoLibraryUsageDescription` in `Info.plist` | `<input type="file" accept="image/*" capture="environment">` |
| **System Dose Alerts** | `POST_NOTIFICATIONS` in `AndroidManifest.xml` | Web `Notification` API (`Notification.requestPermission()`) |
| **Frame Timing Profiler** | `SchedulerBinding.instance.addTimingsCallback` across Android/iOS/Web | Tracks frame build/raster duration (`ms`), FPS & slow frames (`>16ms`) |
| **Build Flavors** | `--dart-define=APP_ENV=dev \| staging \| prod` | Injects runtime title (`CareVault Dev` vs `CareVault`) & `adviceApiUrl` |
