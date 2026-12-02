/// Runtime build configuration supplied via `--dart-define`.
enum BuildFlavor { dev, staging, prod }

class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.appTitle,
    required this.enableDiagnostics,
    required this.adviceApiUrl,
  });

  final BuildFlavor flavor;
  final String appTitle;
  final bool enableDiagnostics;
  final String adviceApiUrl;

  factory AppConfig.fromDartDefines() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    switch (rawEnv.toLowerCase()) {
      case 'prod':
      case 'production':
        return const AppConfig(
          flavor: BuildFlavor.prod,
          appTitle: 'CareVault',
          enableDiagnostics: true,
          adviceApiUrl: 'https://api.adviceslip.com/advice',
        );
      case 'staging':
        return const AppConfig(
          flavor: BuildFlavor.staging,
          appTitle: 'CareVault Staging',
          enableDiagnostics: true,
          adviceApiUrl: 'https://api.adviceslip.com/advice',
        );
      default:
        return const AppConfig(
          flavor: BuildFlavor.dev,
          appTitle: 'CareVault Dev',
          enableDiagnostics: true,
          adviceApiUrl: 'https://api.adviceslip.com/advice',
        );
    }
  }

  String get flavorLabel {
    switch (flavor) {
      case BuildFlavor.prod:
        return 'PRODUCTION';
      case BuildFlavor.staging:
        return 'STAGING';
      case BuildFlavor.dev:
        return 'DEVELOPMENT';
    }
  }
}
