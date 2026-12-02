import 'dart:collection';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

class CapturedErrorEvent {
  const CapturedErrorEvent({
    required this.source,
    required this.message,
    required this.timestamp,
  });

  final String source;
  final String message;
  final DateTime timestamp;
}

/// Global Flutter & platform error catcher surfaced inside Diagnostics.
class ErrorTelemetryService extends ChangeNotifier {
  final List<CapturedErrorEvent> _events = [];
  void Function(FlutterErrorDetails)? _previousFlutterErrorHandler;
  bool _handlersInstalled = false;

  UnmodifiableListView<CapturedErrorEvent> get events =>
      UnmodifiableListView(_events);

  int get errorCount => _events.length;

  void installGlobalHandlers() {
    if (_handlersInstalled) return;
    _handlersInstalled = true;
    _previousFlutterErrorHandler = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      _previousFlutterErrorHandler?.call(details);
      recordError('FlutterError', details.exceptionAsString());
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      recordError('PlatformDispatcher', error.toString());
      return true;
    };
  }

  void restoreHandlers() {
    if (!_handlersInstalled) return;
    FlutterError.onError = _previousFlutterErrorHandler;
    _previousFlutterErrorHandler = null;
    _handlersInstalled = false;
  }

  void recordError(String source, String message) {
    _events.insert(
      0,
      CapturedErrorEvent(
        source: source,
        message: message,
        timestamp: DateTime.now(),
      ),
    );
    if (_events.length > 25) {
      _events.removeLast();
    }
    notifyListeners();
  }

  void triggerSimulatedError() {
    recordError(
      'SimulatedBoundaryCheck',
      'Diagnostic check: verified telemetry capture without app crash.',
    );
  }

  void clear() {
    _events.clear();
    notifyListeners();
  }
}
