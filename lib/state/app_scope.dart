import 'package:material_ui/material_ui.dart';

import '../services/backend.dart';

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.backend, required super.child});

  final Backend backend;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => backend != old.backend;
}
