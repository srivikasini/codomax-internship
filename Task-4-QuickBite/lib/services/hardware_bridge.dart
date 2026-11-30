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

/// GPS coordinate reading or saved delivery address.
class DeviceLocation {
  const DeviceLocation({
    this.id = '',
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.label,
    required this.capturedAt,
    this.addressLine = '',
    this.isMockPreset = false,
    this.isCustom = false,
  });

  final String id;
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final String label;
  final String addressLine;
  final DateTime capturedAt;
  final bool isMockPreset;
  final bool isCustom;

  String get formattedCoords =>
      '${latitude.toStringAsFixed(4)}° N, ${longitude.toStringAsFixed(4)}° E';

  Map<String, dynamic> toJson() => {
        'id': id,
        'latitude': latitude,
        'longitude': longitude,
        'accuracyMeters': accuracyMeters,
        'label': label,
        'addressLine': addressLine,
        'capturedAt': capturedAt.toIso8601String(),
        'isMockPreset': isMockPreset,
        'isCustom': isCustom,
      };

  factory DeviceLocation.fromJson(Map<String, dynamic> json) {
    return DeviceLocation(
      id: (json['id'] as String?) ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 13.0827,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 80.2707,
      accuracyMeters: (json['accuracyMeters'] as num?)?.toDouble() ?? 15.0,
      label: (json['label'] as String?) ?? 'Saved Address',
      addressLine: (json['addressLine'] as String?) ?? '',
      capturedAt: json['capturedAt'] is String
          ? (DateTime.tryParse(json['capturedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      isMockPreset: json['isMockPreset'] as bool? ?? true,
      isCustom: json['isCustom'] as bool? ?? true,
    );
  }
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
