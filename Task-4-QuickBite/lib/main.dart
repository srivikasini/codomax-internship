import 'package:material_ui/material_ui.dart';

import 'app/quickbite_app.dart';
import 'app/theme.dart';
import 'services/error_telemetry_service.dart';

export 'app/quickbite_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final telemetry = ErrorTelemetryService()..installGlobalHandlers();

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: QuickBiteTheme.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: QuickBiteTheme.danger,
                size: 46,
              ),
              const SizedBox(height: 12),
              const Text(
                'Display Error Caught',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: QuickBiteTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                details.exceptionAsString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: QuickBiteTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  };

  runApp(QuickBiteApp(errorTelemetry: telemetry));
}
