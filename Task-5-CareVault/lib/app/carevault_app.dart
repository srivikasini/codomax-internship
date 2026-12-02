import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../screens/auth_screen.dart';
import '../screens/main_shell.dart';
import '../services/cloud_repository.dart';
import '../services/error_telemetry_service.dart';
import '../services/hardware_bridge.dart';
import '../services/health_tip_service.dart';
import '../services/local_health_database.dart';
import '../services/performance_profiler_service.dart';
import '../services/sandbox_cloud_repository.dart';
import '../state/carevault_scope.dart';
import '../state/carevault_store.dart';
import 'theme.dart';

class CareVaultApp extends StatefulWidget {
  const CareVaultApp({
    super.key,
    this.cloudRepository,
    this.httpClient,
    this.hardwareAdapter,
    this.attachProfiler = true,
    this.installErrorHandlers = true,
  });

  final CloudRepository? cloudRepository;
  final http.Client? httpClient;
  final HardwarePlatformAdapter? hardwareAdapter;
  final bool attachProfiler;
  final bool installErrorHandlers;

  @override
  State<CareVaultApp> createState() => _CareVaultAppState();
}

class _CareVaultAppState extends State<CareVaultApp> {
  late final AppConfig _config;
  late final ErrorTelemetryService _telemetry;
  late final PerformanceProfilerService _profiler;
  late final CareVaultStore _store;

  @override
  void initState() {
    super.initState();
    _config = AppConfig.fromDartDefines();
    _telemetry = ErrorTelemetryService();
    if (widget.installErrorHandlers) {
      _telemetry.installGlobalHandlers();
    }
    _profiler = PerformanceProfilerService();
    if (widget.attachProfiler) {
      _profiler.attach();
    }

    _store = CareVaultStore(
      config: _config,
      cloudRepository: widget.cloudRepository ?? SandboxCloudRepository(),
      localDatabase: LocalHealthDatabase(),
      errorTelemetry: _telemetry,
      hardwareAdapter: widget.hardwareAdapter ?? buildHardwareAdapter(),
      healthTipService: HealthTipService(
        client: widget.httpClient,
        endpointUrl: _config.adviceApiUrl,
      ),
    )..initialize();
  }

  @override
  void dispose() {
    _telemetry.restoreHandlers();
    _profiler.dispose();
    _store.dispose();
    _telemetry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CareVaultScope(
      store: _store,
      profiler: _profiler,
      telemetry: _telemetry,
      child: MaterialApp(
        title: _config.appTitle,
        debugShowCheckedModeBanner: false,
        theme: CareVaultTheme.buildTheme(),
        home: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            if (!_store.isInitialized) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return _store.isAuthenticated
                ? const MainShell()
                : const AuthScreen();
          },
        ),
      ),
    );
  }
}
