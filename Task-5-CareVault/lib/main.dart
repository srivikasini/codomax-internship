import 'package:material_ui/material_ui.dart';

import 'app/carevault_app.dart';
import 'services/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cloudRepo = await initializeCloudBackend();
  runApp(CareVaultApp(cloudRepository: cloudRepo));
}
