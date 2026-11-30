import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quickbite_app/config/app_config.dart';
import 'package:quickbite_app/models/food_models.dart';
import 'package:quickbite_app/services/error_telemetry_service.dart';
import 'package:quickbite_app/services/hardware_bridge.dart';
import 'package:quickbite_app/state/quickbite_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHardwareAdapter implements HardwarePlatformAdapter {
  bool failGps = false;
  int notificationsSent = 0;

  @override
  bool get isWebHardwareAvailable => true;

  @override
  DevicePermissionState get notificationPermissionState =>
      DevicePermissionState.prompt;

  @override
  Future<DeviceLocation> getCurrentLocation() async {
    if (failGps) {
      throw StateError('GPS permission denied');
    }
    return DeviceLocation(
      latitude: 12.9716,
      longitude: 77.5946,
      accuracyMeters: 12,
      label: 'Bengaluru GPS',
      capturedAt: DateTime.now(),
    );
  }

  @override
  Future<PickedPhoto?> pickImage({required bool preferCamera}) async {
    return PickedPhoto(
      bytes: Uint8List.fromList([1, 2, 3, 4]),
      fileName: preferCamera ? 'cam.jpg' : 'gal.jpg',
      sourceLabel: preferCamera ? 'Camera' : 'Gallery',
      capturedAt: DateTime.now(),
    );
  }

  @override
  Future<DevicePermissionState> requestNotificationPermission() async =>
      DevicePermissionState.granted;

  @override
  Future<void> showSystemNotification({
    required String title,
    required String body,
  }) async {
    notificationsSent++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('QuickBiteStore & Hardware Integration', () {
    test('calculates cart totals, toppings, coupons, GST, and free delivery',
        () async {
      final telemetry = ErrorTelemetryService();
      final hardware = _FakeHardwareAdapter();
      final store = QuickBiteStore(
        config: AppConfig.fromDartDefines(),
        errorTelemetry: telemetry,
        hardwareAdapter: hardware,
      );
      await store.initialize();

      final dosa = store.allDishes.first; // ₹140
      store.addToCart(dosa, extraTopping: true); // ₹180
      expect(store.cartSubtotalInr, 180);
      expect(store.cartDeliveryFeeInr, 29);

      final msg = store.applyCoupon('WELCOME50');
      expect(msg, contains('applied'));
      expect(store.cartDiscountInr, 50);
      expect(store.cartGstInr, closeTo((180 - 50) * 0.05, 0.01));

      // Add 2 more dosas -> subtotal ₹540 (>= 499 free delivery).
      store.addToCart(dosa, extraTopping: true);
      store.addToCart(dosa, extraTopping: true);
      expect(store.cartDeliveryFeeInr, 0);
    });

    test('handles GPS location, camera photo, orders, and error telemetry',
        () async {
      final telemetry = ErrorTelemetryService();
      final hardware = _FakeHardwareAdapter();
      final store = QuickBiteStore(
        config: AppConfig.fromDartDefines(),
        errorTelemetry: telemetry,
        hardwareAdapter: hardware,
      );
      await store.initialize();

      final gpsErr = await store.detectLiveGpsLocation();
      expect(gpsErr, isNull);
      expect(store.locationPermission, DevicePermissionState.granted);
      expect(store.selectedLocation.latitude, closeTo(12.9716, 0.0001));

      hardware.failGps = true;
      final deniedErr = await store.detectLiveGpsLocation();
      expect(deniedErr, isNotNull);
      expect(store.locationPermission, DevicePermissionState.denied);
      expect(telemetry.errorCount, 1);

      store.addToCart(store.allDishes.first);
      final order = await store.placeOrder();
      expect(order, isNotNull);
      expect(hardware.notificationsSent, 1);

      await store.advanceOrderStatus(order!.id);
      expect(store.orders.first.status, OrderStatus.preparing);
      expect(hardware.notificationsSent, 2);

      final photo = await store.captureOrPickPhoto(fromCamera: true);
      expect(photo, isNotNull);
      store.attachOrderReviewPhoto(
        orderId: order.id,
        photo: photo!,
        note: 'Hot and crispy!',
      );
      expect(store.orders.first.reviewPhoto, isNotNull);
    });

    test(
        'supports dynamic menu CRUD, availability, custom locations, payment methods, and persistence',
        () async {
      final telemetry = ErrorTelemetryService();
      final hardware = _FakeHardwareAdapter();
      final store = QuickBiteStore(
        config: AppConfig.fromDartDefines(),
        errorTelemetry: telemetry,
        hardwareAdapter: hardware,
      );
      await store.initialize();

      final initialCount = store.allDishes.length;
      final customDish = await store.addDish(
        name: 'Paneer Tikka Platter',
        restaurantName: 'Spice Garden Kitchen',
        priceInr: 260,
        category: FoodCategory.southIndian,
        isVeg: true,
        description: 'Smoky tandoor paneer cubes with mint chutney.',
        prepMinutes: 20,
      );
      expect(store.allDishes.length, initialCount + 1);
      expect(store.allDishes.first.id, customDish.id);

      // Marking dish unavailable prevents cart additions and removes active cart items.
      store.addToCart(customDish);
      expect(store.cartCount, 1);
      await store.toggleDishAvailability(customDish.id);
      final toggledDish =
          store.allDishes.firstWhere((d) => d.id == customDish.id);
      expect(toggledDish.isAvailable, isFalse);
      expect(store.cartCount, 0);
      store.addToCart(toggledDish);
      expect(store.cartCount, 0);

      // Deleting a default dish removes it, and restoreDefaultMenu recovers defaults.
      final defaultDish = store.allDishes.firstWhere((d) => !d.isCustom);
      await store.deleteDish(defaultDish.id);
      expect(store.allDishes.any((d) => d.id == defaultDish.id), isFalse);

      // Add & select custom location and payment method.
      final initialLocCount = store.savedLocations.length;
      final customLoc = await store.addCustomLocation(
        label: 'Hostel Block B',
        addressLine: 'Room 204, Guindy Campus, Chennai',
      );
      expect(store.savedLocations.length, initialLocCount + 1);
      expect(store.selectedLocation.id, customLoc.id);

      final initialPayCount = store.paymentMethods.length;
      final customPay = await store.addPaymentMethod(
        channel: PaymentChannel.upi,
        label: 'GPay Personal',
        detail: 'srivi@okaxis',
      );
      expect(store.paymentMethods.length, initialPayCount + 1);
      expect(store.selectedPaymentMethod.id, customPay.id);

      // Reload into a fresh store instance to confirm SharedPreferences persistence.
      final reloadedStore = QuickBiteStore(
        config: AppConfig.fromDartDefines(),
        errorTelemetry: telemetry,
        hardwareAdapter: hardware,
      );
      await reloadedStore.initialize();
      expect(reloadedStore.allDishes.any((d) => d.id == customDish.id), isTrue);
      expect(
          reloadedStore.allDishes.any((d) => d.id == defaultDish.id), isFalse);
      expect(
          reloadedStore.savedLocations.any((l) => l.id == customLoc.id), isTrue);
      expect(
          reloadedStore.paymentMethods.any((p) => p.id == customPay.id), isTrue);

      // Delete custom location & payment method, and restore default menu.
      await reloadedStore.deleteSavedLocation(customLoc.id);
      expect(
          reloadedStore.savedLocations.any((l) => l.id == customLoc.id), isFalse);
      await reloadedStore.deletePaymentMethod(customPay.id);
      expect(reloadedStore.paymentMethods.any((p) => p.id == customPay.id),
          isFalse);
      await reloadedStore.restoreDefaultMenu();
      expect(
          reloadedStore.allDishes.any((d) => d.id == defaultDish.id), isTrue);
    });
  });
}
