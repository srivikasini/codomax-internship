import 'package:material_ui/material_ui.dart';

import '../services/error_telemetry_service.dart';
import '../services/performance_profiler_service.dart';
import 'carevault_store.dart';

/// Dependency-injection scope exposing Store, Profiler & Error Telemetry.
class CareVaultScope extends InheritedWidget {
  const CareVaultScope({
    super.key,
    required this.store,
    required this.profiler,
    required this.telemetry,
    required super.child,
  });

  final CareVaultStore store;
  final PerformanceProfilerService profiler;
  final ErrorTelemetryService telemetry;

  static CareVaultScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CareVaultScope>();
    assert(scope != null, 'CareVaultScope not found in widget tree');
    return scope!;
  }

  @override
  bool updateShouldNotify(CareVaultScope oldWidget) =>
      store != oldWidget.store ||
      profiler != oldWidget.profiler ||
      telemetry != oldWidget.telemetry;
}
