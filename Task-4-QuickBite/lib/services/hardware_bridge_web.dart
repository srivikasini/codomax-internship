import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'hardware_bridge.dart';

HardwarePlatformAdapter createHardwareAdapter() => _WebHardwareAdapter();

@JS('navigator')
external JSObject get _navigator;

@JS('document')
external _JSDocument get _document;

@JS('Notification')
extension type _JSNotification._(JSObject _) implements JSObject {
  external factory _JSNotification(
    String title, [
    _JSNotificationOptions options,
  ]);
  external static String get permission;
  external static JSPromise<JSString> requestPermission();
}

extension type _JSNotificationOptions._(JSObject _) implements JSObject {
  external factory _JSNotificationOptions({String? body, String? tag});
}

extension type _JSDocument._(JSObject _) implements JSObject {
  external _JSInputElement createElement(String tagName);
}

extension type _JSInputElement._(JSObject _) implements JSObject {
  external set type(String value);
  external set accept(String value);
  external set capture(String value);
  external set onchange(JSFunction? handler);
  external _JSFileList? get files;
  external void click();
}

extension type _JSFileList._(JSObject _) implements JSObject {
  external int get length;
  external _JSFile? item(int index);
}

extension type _JSFile._(JSObject _) implements JSObject {
  external String get name;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

extension type _JSGeolocation._(JSObject _) implements JSObject {
  external void getCurrentPosition(
    JSFunction successCallback,
    JSFunction errorCallback,
    _JSGeoOptions options,
  );
}

extension type _JSGeoOptions._(JSObject _) implements JSObject {
  external factory _JSGeoOptions({
    bool enableHighAccuracy,
    int timeout,
    int maximumAge,
  });
}

extension type _JSGeoPosition._(JSObject _) implements JSObject {
  external _JSGeoCoords get coords;
}

extension type _JSGeoCoords._(JSObject _) implements JSObject {
  external double get latitude;
  external double get longitude;
  external double? get accuracy;
}

extension type _JSGeoError._(JSObject _) implements JSObject {
  external int get code;
  external String get message;
}

class _WebHardwareAdapter implements HardwarePlatformAdapter {
  @override
  bool get isWebHardwareAvailable => true;

  @override
  DevicePermissionState get notificationPermissionState {
    if (!globalContext.has('Notification')) {
      return DevicePermissionState.denied;
    }
    try {
      switch (_JSNotification.permission) {
        case 'granted':
          return DevicePermissionState.granted;
        case 'denied':
          return DevicePermissionState.denied;
        default:
          return DevicePermissionState.prompt;
      }
    } catch (_) {
      return DevicePermissionState.unknown;
    }
  }

  @override
  Future<DeviceLocation> getCurrentLocation() async {
    if (!_navigator.has('geolocation')) {
      throw StateError('Geolocation API is not supported by this browser.');
    }

    final geolocation = _navigator.getProperty('geolocation'.toJS) as _JSGeolocation;
    final completer = Completer<DeviceLocation>();

    final onSuccess = ((_JSGeoPosition pos) {
      if (completer.isCompleted) return;
      final coords = pos.coords;
      completer.complete(
        DeviceLocation(
          latitude: coords.latitude,
          longitude: coords.longitude,
          accuracyMeters: coords.accuracy ?? 25.0,
          label: 'Live GPS Coordinates',
          capturedAt: DateTime.now(),
          isMockPreset: false,
        ),
      );
    }).toJS;

    final onError = ((_JSGeoError err) {
      if (completer.isCompleted) return;
      completer.completeError(
        StateError(
          err.code == 1
              ? 'Location permission denied in browser.'
              : 'Unable to acquire GPS fix: ${err.message}',
        ),
      );
    }).toJS;

    geolocation.getCurrentPosition(
      onSuccess,
      onError,
      _JSGeoOptions(
        enableHighAccuracy: true,
        timeout: 10000,
        maximumAge: 30000,
      ),
    );

    return completer.future;
  }

  @override
  Future<PickedPhoto?> pickImage({required bool preferCamera}) async {
    final input = _document.createElement('input')
      ..type = 'file'
      ..accept = 'image/*';
    if (preferCamera) {
      input.capture = 'environment';
    }

    final completer = Completer<PickedPhoto?>();
    input.onchange = ((JSObject _) async {
      try {
        final fileList = input.files;
        if (fileList == null || fileList.length == 0) {
          if (!completer.isCompleted) completer.complete(null);
          return;
        }
        final file = fileList.item(0);
        if (file == null) {
          if (!completer.isCompleted) completer.complete(null);
          return;
        }
        final buffer = await file.arrayBuffer().toDart;
        final bytes = Uint8List.view(buffer.toDart);
        if (!completer.isCompleted) {
          completer.complete(
            PickedPhoto(
              bytes: bytes,
              fileName: file.name,
              sourceLabel: preferCamera ? 'Camera' : 'Gallery',
              capturedAt: DateTime.now(),
            ),
          );
        }
      } catch (e) {
        if (!completer.isCompleted) completer.completeError(e);
      }
    }).toJS;

    input.click();

    return completer.future.timeout(
      const Duration(seconds: 60),
      onTimeout: () => null,
    );
  }

  @override
  Future<DevicePermissionState> requestNotificationPermission() async {
    if (!globalContext.has('Notification')) {
      return DevicePermissionState.denied;
    }
    try {
      final result = (await _JSNotification.requestPermission().toDart).toDart;
      switch (result) {
        case 'granted':
          return DevicePermissionState.granted;
        case 'denied':
          return DevicePermissionState.denied;
        default:
          return DevicePermissionState.prompt;
      }
    } catch (_) {
      return notificationPermissionState;
    }
  }

  @override
  Future<void> showSystemNotification({
    required String title,
    required String body,
  }) async {
    if (notificationPermissionState != DevicePermissionState.granted) return;
    try {
      _JSNotification(
        title,
        _JSNotificationOptions(body: body, tag: 'quickbite-order'),
      );
    } catch (_) {
      // Ignore notification errors in restricted browser contexts.
    }
  }
}
