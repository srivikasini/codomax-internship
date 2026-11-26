import 'package:material_ui/material_ui.dart';

import '../controllers/app_scope.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cloud_controller.dart';
import '../screens/auth_screen.dart';
import '../screens/main_shell.dart';
import '../services/cloud_repository.dart';
import '../services/rest_api_service.dart';
import '../services/sandbox_cloud_repository.dart';
import 'theme.dart';

/// Root CloudPulse widget managing auth gate, cloud sync, and live REST feed.
class CloudPulseApp extends StatefulWidget {
  const CloudPulseApp({
    super.key,
    this.repository,
    this.apiService,
    this.autoLoadFeed = true,
  });

  final CloudRepository? repository;
  final RestApiService? apiService;
  final bool autoLoadFeed;

  @override
  State<CloudPulseApp> createState() => _CloudPulseAppState();
}

class _CloudPulseAppState extends State<CloudPulseApp> {
  late final CloudRepository _repository;
  late final bool _ownsRepository;
  late final AuthController _authController;
  late final CloudController _cloudController;

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? SandboxCloudRepository();
    _authController = AuthController(repository: _repository);
    _cloudController = CloudController(
      repository: _repository,
      apiService: widget.apiService,
    );

    _authController.addListener(_syncUserToCloud);
    _syncUserToCloud();
  }

  void _syncUserToCloud() {
    final user = _authController.user;
    _cloudController.bindUser(user);
    if (user != null && widget.autoLoadFeed) {
      _cloudController.loadLiveFeed();
    }
  }

  @override
  void dispose() {
    _authController.removeListener(_syncUserToCloud);
    _authController.dispose();
    _cloudController.dispose();
    if (_ownsRepository) {
      _repository.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      authController: _authController,
      cloudController: _cloudController,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'CloudPulse',
        theme: CloudTheme.light(),
        home: ListenableBuilder(
          listenable: _authController,
          builder: (context, _) {
            if (_authController.isInitializing) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(color: CloudTheme.primary),
                ),
              );
            }
            if (!_authController.isAuthenticated) {
              return const AuthScreen();
            }
            return const MainShell();
          },
        ),
      ),
    );
  }
}
