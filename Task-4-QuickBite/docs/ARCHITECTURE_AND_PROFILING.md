# Architecture, Hardware APIs, Profiling & Build Configuration

Technical reference for **QuickBite** (`Task-4-QuickBite` — Advanced Mobile Development).

---

## 1. Advanced State Architecture (`QuickBiteStore`)

`lib/state/quickbite_store.dart` follows an action-dispatched store pattern (`ChangeNotifier` + `QuickBiteScope` `InheritedWidget`):
- Immutable model snapshots (`MenuDish`, `Restaurant`, `CartItem`, `FoodOrder`)
- Every mutation (`CART_ADD`, `APPLY_COUPON`, `GPS_FIX`, `CAMERA_CAPTURE`, `ORDER_PLACED`, `ORDER_STATUS`, `ERROR_CAPTURED`) appends a timestamped `StoreActionLog` entry inspectable in **Diagnostics → State Action Log**.
- Favorites persist locally via `SharedPreferences`.

---

## 2. Device Permissions & Hardware APIs

### Platform Manifests
- **Android** (`android/app/src/main/AndroidManifest.xml`):
  - `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `CAMERA`, `READ_MEDIA_IMAGES`, `POST_NOTIFICATIONS`
- **iOS** (`ios/Runner/Info.plist`):
  - `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`

### Web Hardware Bridge (`lib/services/hardware_bridge_web.dart`)
- **GPS Location**: Uses `navigator.geolocation.getCurrentPosition` via `dart:js_interop` with high-accuracy options, timeout handling, and permission state tracking (`Granted` / `Denied`), plus preset zone fallback.
- **Camera Overlay & Gallery**: `CameraOverlayScreen` renders a custom-painted viewfinder reticle (`_CameraReticlePainter` with 3x3 framing grid & flash toggle) and triggers `<input type="file" accept="image/*">` (with `capture="environment"` for camera capture vs. gallery picker), reading bytes via `FileReader.arrayBuffer()`.
- **System Notifications**: Requests browser `Notification.requestPermission()` and posts order-status alerts on order placement and status transitions.

---

## 3. Error Catching & Performance Profiling

- **Global Error Telemetry (`lib/services/error_telemetry_service.dart`)**:
  - Hooks `FlutterError.onError` and `PlatformDispatcher.instance.onError` in `lib/main.dart`, plus `ErrorWidget.builder` fallback UI.
  - Captures structured `CapturedErrorLog` entries (source, message, timestamp, stack preview) visible in **Diagnostics → Global Error Boundary**.
- **Frame Timing Profiler (`lib/services/performance_profiler_service.dart`)**:
  - Hooks `SchedulerBinding.instance.addTimingsCallback` to compute rolling **Average Build (ms)**, **Average Raster (ms)**, **Estimated FPS**, **Total Frames**, and **Slow Frames (>16.67 ms)**.

---

## 4. Build Configurations & Flavors (`lib/config/app_config.dart`)

Switch environments at compile time with `--dart-define=APP_ENV=<env>`:

| Flavor | Command Flag | App Title | Delivery Fee | Diagnostics HUD |
|---|---|---|---|---|
| `dev` (default) | `--dart-define=APP_ENV=dev` | `QuickBite Dev` | `₹29` | Enabled |
| `staging` | `--dart-define=APP_ENV=staging` | `QuickBite Staging` | `₹25` | Enabled |
| `prod` | `--dart-define=APP_ENV=prod` | `QuickBite` | `₹29` | Disabled |

Example production web build:
```powershell
flutter build web --dart-define=APP_ENV=prod
```
