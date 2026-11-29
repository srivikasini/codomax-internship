import 'package:material_ui/material_ui.dart';

import '../services/error_telemetry_service.dart';
import '../services/performance_profiler_service.dart';
import '../state/quickbite_store.dart';

/// Provides [QuickBiteStore], [PerformanceProfilerService], and [ErrorTelemetryService] down the tree.
class QuickBiteScope extends InheritedWidget {
  const QuickBiteScope({
    super.key,
    required this.store,
    required this.profiler,
    required this.errorTelemetry,
    required super.child,
  });

  final QuickBiteStore store;
  final PerformanceProfilerService profiler;
  final ErrorTelemetryService errorTelemetry;

  static QuickBiteScope of(BuildContext context, {bool listen = false}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<QuickBiteScope>()
        : context.getInheritedWidgetOfExactType<QuickBiteScope>();
    assert(scope != null, 'No QuickBiteScope found in widget tree.');
    return scope!;
  }

  @override
  bool updateShouldNotify(QuickBiteScope oldWidget) {
    return store != oldWidget.store ||
        profiler != oldWidget.profiler ||
        errorTelemetry != oldWidget.errorTelemetry;
  }
}
