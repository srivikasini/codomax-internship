# QuickBite — Food Ordering, Hardware APIs & Profiling App

**Codomax Internship — Task 4: Advanced Mobile Development**

QuickBite is a feature-rich Flutter food ordering and delivery prototype demonstrating action-logged state management, live GPS coordinates, a custom camera viewfinder overlay + gallery picker, system notifications, device permissions, live frame-timing profiling, global error catching, and `--dart-define` build flavors.

---

## Project Overview

Built with **Flutter**, **Dart**, and **Material 3** using INR (`₹`) pricing, QuickBite combines a complete food-ordering flow (restaurant catalog, veg/category filters, dish add-ons, promo coupons, GST calculation, and live order timeline) with real device hardware APIs and an interactive **Hardware & Profiling** diagnostics console.

---

## Features

- **Menu & Restaurant Discovery (`HomeScreen`)**:
  - Live GPS location selector (browser Geolocation coordinates + saved city presets + **Add New** custom delivery addresses with deletion), search bar, category chips (`All`, `South Indian`, `Biryani`, `Pizza`, `Desserts`, `Beverages`), Veg-only filter, favorite kitchens, and dish customization modal (`+₹40` extra topping).
  - Full menu management persisted via `SharedPreferences`: add new Veg/Non-Veg dishes (**New Dish**), mark items **Unavailable Today** / **Available**, delete unavailable or unwanted default dishes, and **Restore Default Menu**.
- **Cart & INR Checkout (`CartScreen`)**:
  - Quantity steppers, promo codes (`WELCOME50` for `₹50` off, `QUICK20` for `20%` off up to `₹120`), 5% GST calculation, free delivery above `₹499`, GPS delivery readout, and dynamic saved payment methods (**Add Payment** supporting `UPI`, `Card`, `NetBanking`, `Wallet`, and `Cash on Delivery`).
- **Order Tracking & Camera Photo Review (`OrdersScreen`, `CameraOverlayScreen`)**:
  - 4-stage live order timeline (`Placed` → `Preparing` → `Out for Delivery` → `Delivered`) with push/browser notification alerts.
  - Custom-painted **Camera Overlay** viewfinder (3x3 framing grid + flash indicator) supporting both **Capture Camera** and **Gallery** image upload attached directly to delivered/active orders.
- **Hardware Permissions, Profiling & Error Telemetry (`DiagnosticsScreen`)**:
  - Tracks `Location`, `Camera`, `Gallery`, and `Notifications` permissions.
  - **Live Frame Profiler** (`SchedulerBinding` build/raster `ms`, estimated FPS, slow-frame counter).
  - **Global Error Boundary** (`FlutterError.onError` + `PlatformDispatcher.instance.onError` + `Simulate Error` test button).
  - **Build Flavors** (`dev`, `staging`, `prod` via `--dart-define=APP_ENV=...`) and **State Action Log**.

---

## Technologies Used

- **Framework**: Flutter `3.50.1` (Material 3 via `material_ui: ^1.11.1`)
- **Language**: Dart `3.14.0`
- **Hardware & Browser APIs**: `dart:js_interop` (Geolocation API, `<input type="file" capture>` Camera/Gallery `FileReader`, Web Notifications API) + Android/iOS permission manifests
- **Profiling & Error Telemetry**: `SchedulerBinding.addTimingsCallback`, `FlutterError.onError`, `PlatformDispatcher.instance.onError`
- **Persistence**: `shared_preferences: ^2.5.6`
- **Testing & Linting**: `flutter_test`, `flutter_lints: ^6.0.0`

---

## Project Structure

```text
Task-4-QuickBite/
├── android/app/src/main/AndroidManifest.xml  # Location, Camera, Media & Notification permissions
├── ios/Runner/Info.plist                     # iOS privacy usage descriptions
├── docs/
│   └── ARCHITECTURE_AND_PROFILING.md         # State, hardware, profiling & build flavor reference
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── quickbite_app.dart
│   │   └── theme.dart
│   ├── config/
│   │   └── app_config.dart                   # dev / staging / prod --dart-define flavors
│   ├── models/
│   │   └── food_models.dart
│   ├── screens/
│   │   ├── camera_overlay_screen.dart        # CustomPainter reticle + Camera/Gallery capture
│   │   ├── cart_screen.dart
│   │   ├── diagnostics_screen.dart           # Permissions, Frame Profiler, Error Log, Action Log
│   │   ├── home_screen.dart
│   │   ├── main_shell.dart
│   │   └── orders_screen.dart
│   ├── services/
│   │   ├── error_telemetry_service.dart
│   │   ├── hardware_bridge.dart
│   │   ├── hardware_bridge_stub.dart
│   │   ├── hardware_bridge_web.dart
│   │   └── performance_profiler_service.dart
│   ├── state/
│   │   ├── quickbite_scope.dart
│   │   └── quickbite_store.dart
│   └── widgets/
│       └── veg_badge.dart
├── test/
│   ├── quickbite_store_test.dart
│   └── widget_test.dart
├── pubspec.yaml
└── README.md
```

---

## How to Run & Test

### 1. Install Dependencies & Verify (`5` tests passing)
```powershell
cd C:\src\codomax-internship\Task-4-QuickBite
flutter pub get
flutter analyze
flutter test
```

### 2. Run in Chrome (Default `dev` Flavor)
```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8098
```
Open **`http://127.0.0.1:8098`** in Chrome.

### 3. Build with Production Flavor & Profile Mode
```powershell
flutter build web --dart-define=APP_ENV=prod
flutter run -d chrome --profile
```

---

## Detailed Demo Walkthrough

1. **Menu CRUD, Custom Locations & Customization (`Menu` Tab)**:
   - Tap the top location bar → click **Detect Live GPS Coordinates**, pick a saved preset, or click **Add New** to save a custom delivery address (or delete custom locations).
   - Tap **New Dish** to create a custom Veg/Non-Veg menu item, or open the three-dot menu on any dish to mark it **Unavailable Today** or **Delete Dish** (with **Restore Default Menu** when cleared).
   - Test **Veg** filter, category chips (`South Indian`, `Biryani`, `Pizza`), and search (`"dosa"`).
   - Tap **Add** on `"Ghee Roast Masala Dosa"`, check **Add Extra Cheese / Ghee Dip (`+₹40`)**, and add it to Cart.
2. **Promo Coupons & Custom Payments (`Cart` Tab)**:
   - Open **Cart**, apply coupon **`WELCOME50`** (shows `-₹50` discount and live 5% GST recalculation), tap **Add Payment** to add a custom UPI/Card/NetBanking/Wallet/COD option or pick an existing payment method, and tap **Place Order**.
3. **Live Order Timeline & Camera Overlay (`Orders` Tab)**:
   - Tap **Advance Status** to progress the order (`Order Placed` → `Preparing in Kitchen` → `Out for Delivery` → `Delivered`) and trigger notifications.
   - Tap **Camera / Gallery Photo** to open the **Camera Overlay** viewfinder, toggle the framing grid, capture/upload an image via **Capture Camera** or **Gallery**, add a note, and attach it to the order.
4. **Hardware Permissions, Frame Profiler & Error Boundary (`Diagnostics` Tab)**:
   - Inspect **Build Configuration** (`dev` / `prod`), **Device Hardware & Permissions** (test **Fetch GPS**, **Camera Overlay**, **Allow Alerts**), **Live Frame Profiler** (`FPS`, build/raster `ms`, slow frames), **Global Error Boundary** (click **Simulate Error** to watch it catch and log), and **State Action Log**.
