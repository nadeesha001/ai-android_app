import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'config.dart';
import 'services/backend.dart';
import 'services/demo_backend.dart';
import 'services/firebase_backend.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Backend backend;
  if (AppConfig.hasFirebase) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: AppConfig.apiKey,
        appId: AppConfig.appId,
        messagingSenderId: AppConfig.senderId,
        projectId: AppConfig.projectId,
      ),
    );
    backend = FirebaseBackend();
  } else {
    backend = DemoBackend();
  }
  runApp(CareerPilotApp(backend: backend));
}
