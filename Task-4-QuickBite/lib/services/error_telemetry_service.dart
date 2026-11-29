import 'dart:collection';

import 'package:flutter/foundation.dart';

/// Structured error event captured by QuickBite's global error boundaries.
class CapturedErrorLog {
  const CapturedErrorLog({
    required this.source,
    required this.message,
    required this.timestamp,
    this.stackPreview = '',
  });

  final String source;
  final String message;
  final DateTime timestamp;
  final String stackPreview;
}

/// Central error-catching service capturing Flutter framework and async platform errors.
class ErrorTelemetryService extends ChangeNotifier {
  static const int maxLogs = 30;

  final List<CapturedErrorLog> _logs = [];

  UnmodifiableListView<CapturedErrorLog> get logs => UnmodifiableListView(_logs);
  int get errorCount => _logs.length;

  /// Installs [FlutterError.onError] and [PlatformDispatcher.instance.onError].
  void installGlobalHandlers() {
    FlutterError.onError = (FlutterErrorDetails details) {
      recordError(
        source: 'FlutterError',
        error: details.exception,
        stackTrace: details.stack,
      );
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      recordError(
        source: 'PlatformDispatcher',
        error: error,
        stackTrace: stack,
      );
      return true;
    };
  }

  void recordError({
    required String source,
    required Object error,
    StackTrace? stackTrace,
  }) {
    final stackLines = stackTrace
            ?.toString()
            .split('\n')
            .take(3)
            .join('\n') ??
        '';
    _logs.insert(
      0,
      CapturedErrorLog(
        source: source,
        message: error.toString(),
        timestamp: DateTime.now(),
        stackPreview: stackLines,
      ),
    );
    if (_logs.length > maxLogs) {
      _logs.removeRange(maxLogs, _logs.length);
    }
    notifyListeners();
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }
}
