import 'package:careerpilot_ai/app.dart';
import 'package:careerpilot_ai/services/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('sign in opens the home screen', (tester) async {
    await tester.pumpWidget(
      CareerPilotApp(backend: DemoBackend(delay: Duration.zero)),
    );
    await tester.pumpAndSettle();
    expect(find.text('CareerPilot AI'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'sam@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, sam'), findsOneWidget);
    expect(find.text('Analyse CV'), findsOneWidget);
  });

  testWidgets('Firebase sign-in screen does not show a Google button', (
    tester,
  ) async {
    await tester.pumpWidget(CareerPilotApp(backend: _FirebaseModeBackend()));
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsNothing);
  });
}

class _FirebaseModeBackend extends DemoBackend {
  @override
  bool get isDemo => false;
}
