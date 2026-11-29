import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../screens/main_shell.dart';
import '../services/error_telemetry_service.dart';
import '../services/hardware_bridge.dart';
import '../services/performance_profiler_service.dart';
import '../state/quickbite_scope.dart';
import '../state/quickbite_store.dart';
import 'theme.dart';

/// Root QuickBite application wiring state store, profiler, and error telemetry.
class QuickBiteApp extends StatefulWidget {
  const QuickBiteApp({
    super.key,
    this.config,
    this.store,
    this.profiler,
    this.errorTelemetry,
    this.hardwareAdapter,
    this.attachProfiler = true,
  });

  final AppConfig? config;
  final QuickBiteStore? store;
  final PerformanceProfilerService? profiler;
  final ErrorTelemetryService? errorTelemetry;
  final HardwarePlatformAdapter? hardwareAdapter;
  final bool attachProfiler;

  @override
  State<QuickBiteApp> createState() => _QuickBiteAppState();
}

class _QuickBiteAppState extends State<QuickBiteApp> {
  late final AppConfig _config;
  late final ErrorTelemetryService _errorTelemetry;
  late final PerformanceProfilerService _profiler;
  late final QuickBiteStore _store;

  late final bool _ownsTelemetry;
  late final bool _ownsProfiler;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    _config = widget.config ?? AppConfig.fromDartDefines();

    _ownsTelemetry = widget.errorTelemetry == null;
    _errorTelemetry = widget.errorTelemetry ?? ErrorTelemetryService();

    _ownsProfiler = widget.profiler == null;
    _profiler = widget.profiler ?? PerformanceProfilerService();
    if (widget.attachProfiler) {
      _profiler.attach();
    }

    _ownsStore = widget.store == null;
    _store = widget.store ??
        QuickBiteStore(
          config: _config,
          errorTelemetry: _errorTelemetry,
          hardwareAdapter: widget.hardwareAdapter,
        );
    _store.initialize();
  }

  @override
  void dispose() {
    if (_ownsStore) _store.dispose();
    if (_ownsProfiler) _profiler.dispose();
    if (_ownsTelemetry) _errorTelemetry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return QuickBiteScope(
      store: _store,
      profiler: _profiler,
      errorTelemetry: _errorTelemetry,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: _config.appName,
        theme: QuickBiteTheme.light(),
        home: const MainShell(),
      ),
    );
  }
}
