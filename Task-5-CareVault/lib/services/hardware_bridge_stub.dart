import 'dart:typed_data';

import 'hardware_bridge.dart';

HardwarePlatformAdapter createHardwareAdapter() => _NativeFallbackHardware();

/// Native Android/iOS/Test adapter returning simulated hardware payloads cleanly.
class _NativeFallbackHardware implements HardwarePlatformAdapter {
  DevicePermissionState _notifState = DevicePermissionState.prompt;

  @override
  bool get isWebHardwareAvailable => false;

  @override
  DevicePermissionState get notificationPermissionState => _notifState;

  @override
  Future<DeviceLocation> getCurrentLocation() async {
    return DeviceLocation(
      latitude: 13.0418,
      longitude: 80.2341,
      accuracyMeters: 16.0,
      label: 'T. Nagar Care Zone, Chennai',
      capturedAt: DateTime.now(),
    );
  }

  @override
  Future<PickedPhoto?> pickImage({required bool preferCamera}) async {
    return PickedPhoto(
      bytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
      fileName: preferCamera ? 'prescription_scan.png' : 'lab_report.png',
      sourceLabel: preferCamera ? 'Camera Scan' : 'Gallery',
      capturedAt: DateTime.now(),
    );
  }

  @override
  Future<DevicePermissionState> requestNotificationPermission() async {
    _notifState = DevicePermissionState.granted;
    return _notifState;
  }

  @override
  Future<void> showSystemNotification({
    required String title,
    required String body,
  }) async {}
}
