/// Supported runtime build flavors configured via `--dart-define=APP_ENV=prod`.
enum AppEnvironment {
  dev,
  staging,
  prod;

  String get label {
    switch (this) {
      case AppEnvironment.dev:
        return 'Development';
      case AppEnvironment.staging:
        return 'Staging';
      case AppEnvironment.prod:
        return 'Production';
    }
  }
}

/// Compile-time and environment-driven build configuration for QuickBite.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appName,
    required this.apiBaseUrl,
    required this.deliveryFeeInr,
    required this.gstRate,
    required this.enableDiagnosticsHud,
  });

  final AppEnvironment environment;
  final String appName;
  final String apiBaseUrl;
  final double deliveryFeeInr;
  final double gstRate;
  final bool enableDiagnosticsHud;

  static AppConfig fromDartDefines() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    switch (rawEnv.toLowerCase()) {
      case 'prod':
        return const AppConfig(
          environment: AppEnvironment.prod,
          appName: 'QuickBite',
          apiBaseUrl: 'https://api.quickbite.example.com/v1',
          deliveryFeeInr: 29.0,
          gstRate: 0.05,
          enableDiagnosticsHud: false,
        );
      case 'staging':
        return const AppConfig(
          environment: AppEnvironment.staging,
          appName: 'QuickBite Staging',
          apiBaseUrl: 'https://staging-api.quickbite.example.com/v1',
          deliveryFeeInr: 25.0,
          gstRate: 0.05,
          enableDiagnosticsHud: true,
        );
      case 'dev':
      default:
        return const AppConfig(
          environment: AppEnvironment.dev,
          appName: 'QuickBite Dev',
          apiBaseUrl: 'http://127.0.0.1:8098/mock-v1',
          deliveryFeeInr: 29.0,
          gstRate: 0.05,
          enableDiagnosticsHud: true,
        );
    }
  }
}
