import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import 'cloud_repository.dart';
import 'firebase_cloud_repository.dart';
import 'sandbox_cloud_repository.dart';

/// Checks whether real Firebase credentials have been configured.
bool hasValidFirebaseConfig(FirebaseOptions options) {
  return options.apiKey.trim().isNotEmpty &&
      !options.apiKey.contains('YOUR_') &&
      options.projectId.trim().isNotEmpty &&
      !options.projectId.contains('YOUR_');
}

/// Initializes Firebase when configured; otherwise falls back to [SandboxCloudRepository].
Future<CloudRepository> initializeCloudBackend() async {
  final options = DefaultFirebaseOptions.currentPlatform;
  if (!hasValidFirebaseConfig(options)) {
    return SandboxCloudRepository();
  }

  try {
    await Firebase.initializeApp(options: options);
    return FirebaseCloudRepository();
  } catch (_) {
    return SandboxCloudRepository();
  }
}
