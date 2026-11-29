import 'hardware_bridge.dart';

HardwarePlatformAdapter createHardwareAdapter() => _StubHardwareAdapter();

class _StubHardwareAdapter implements HardwarePlatformAdapter {
  @override
  bool get isWebHardwareAvailable => false;

  @override
  DevicePermissionState get notificationPermissionState =>
      DevicePermissionState.prompt;

  @override
  Future<DeviceLocation> getCurrentLocation() async {
    return DeviceLocation(
      latitude: 13.0827,
      longitude: 80.2707,
      accuracyMeters: 18,
      label: 'Chennai Central (Simulated GPS)',
      capturedAt: DateTime.now(),
      isMockPreset: true,
    );
  }

  @override
  Future<PickedPhoto?> pickImage({required bool preferCamera}) async => null;

  @override
  Future<DevicePermissionState> requestNotificationPermission() async =>
      DevicePermissionState.granted;

  @override
  Future<void> showSystemNotification({
    required String title,
    required String body,
  }) async {}
}
