import 'package:material_ui/material_ui.dart';

import 'app/cloudpulse_app.dart';
import 'app/theme.dart';
import 'services/firebase_bootstrap.dart';

export 'app/cloudpulse_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: CloudTheme.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: CloudTheme.danger,
                size: 46,
              ),
              const SizedBox(height: 12),
              const Text(
                'Unexpected display error',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: CloudTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                details.exceptionAsString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: CloudTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  };

  final repository = await initializeCloudBackend();
  runApp(CloudPulseApp(repository: repository));
}
