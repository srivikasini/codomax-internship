import 'dart:typed_data';

export 'hardware_bridge_stub.dart'
    if (dart.library.js_interop) 'hardware_bridge_web.dart';

/// Permission state tracked for device hardware modules.
enum DevicePermissionState {
  unknown,
  granted,
  denied,
  prompt;

  String get label {
    switch (this) {
      case DevicePermissionState.unknown:
        return 'Not checked';
      case DevicePermissionState.granted:
        return 'Granted';
      case DevicePermissionState.denied:
        return 'Denied';
      case DevicePermissionState.prompt:
        return 'Prompt ready';
    }
  }
}

/// GPS coordinate reading captured from device hardware or manual preset.
class DeviceLocation {
  const DeviceLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.label,
    required this.capturedAt,
    this.isMockPreset = false,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final String label;
  final DateTime capturedAt;
  final bool isMockPreset;

  String get formattedCoords =>
      '${latitude.toStringAsFixed(4)}° N, ${longitude.toStringAsFixed(4)}° E';
}

/// Image captured via camera overlay or selected from device gallery.
class PickedPhoto {
  const PickedPhoto({
    required this.bytes,
    required this.fileName,
    required this.sourceLabel,
    required this.capturedAt,
  });

  final Uint8List bytes;
  final String fileName;
  final String sourceLabel;
  final DateTime capturedAt;
}

/// Contract for platform hardware adapters (Web JS APIs vs non-web fallback).
abstract class HardwarePlatformAdapter {
  bool get isWebHardwareAvailable;
  DevicePermissionState get notificationPermissionState;

  Future<DeviceLocation> getCurrentLocation();
  Future<PickedPhoto?> pickImage({required bool preferCamera});
  Future<DevicePermissionState> requestNotificationPermission();
  Future<void> showSystemNotification({
    required String title,
    required String body,
  });
}
