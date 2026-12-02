import 'dart:typed_data';

import 'hardware_bridge_stub.dart'
    if (dart.library.js_interop) 'hardware_bridge_web.dart';

enum DevicePermissionState {
  granted('Granted'),
  prompt('Not Requested'),
  denied('Denied'),
  unknown('Unavailable');

  const DevicePermissionState(this.label);
  final String label;
}

class DeviceLocation {
  const DeviceLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.label,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final String label;
  final DateTime capturedAt;

  String get formattedCoords =>
      '${latitude.toStringAsFixed(4)}° N, ${longitude.toStringAsFixed(4)}° E';
}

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

HardwarePlatformAdapter buildHardwareAdapter() => createHardwareAdapter();
