import 'package:material_ui/material_ui.dart';

import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/backend.dart';
import 'state/app_scope.dart';
import 'widgets/futuristic.dart';

class CareerPilotApp extends StatefulWidget {
  const CareerPilotApp({super.key, required this.backend});

  final Backend backend;

  @override
  State<CareerPilotApp> createState() => _CareerPilotAppState();
}

class _CareerPilotAppState extends State<CareerPilotApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final Stream<AppUser?> _auth = widget.backend.authChanges();
  String? _userId;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      backend: widget.backend,
      child: MaterialApp(
        title: 'CareerPilot AI',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigator,
        theme: appTheme(),
        home: StreamBuilder<AppUser?>(
          stream: _auth,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const GlowScaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final user = snapshot.data;
            // Close any screens belonging to the previous session.
            if (_userId != user?.id) {
              _userId = user?.id;
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _navigator.currentState?.popUntil((r) => r.isFirst),
              );
            }
            return user == null
                ? const AuthScreen()
                : HomeShell(key: ValueKey(user.id), user: user);
          },
        ),
      ),
    );
  }
}
