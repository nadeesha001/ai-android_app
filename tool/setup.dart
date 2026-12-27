// Generates the Android project and applies the settings this app needs.
// Run from the project root:  dart tool/setup.dart
import 'dart:io';

Future<void> main() async {
  final create = await Process.start(
    'flutter',
    [
      'create',
      '--platforms=android',
      '--org=lk.careerpilot',
      '--project-name=careerpilot_ai',
      '.',
    ],
    runInShell: true,
    mode: ProcessStartMode.inheritStdio,
  );
  if (await create.exitCode != 0) exit(1);

  _edit('android/app/src/main/AndroidManifest.xml', (xml) {
    if (!xml.contains('android.permission.INTERNET')) {
      xml = xml.replaceFirst(
        '<application',
        '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
      );
    }
    // Lets url_launcher find a browser for PayPal on Android 11+.
    if (!xml.contains('android:scheme="https"')) {
      const intent =
          '<intent><action android:name="android.intent.action.VIEW"/>'
          '<data android:scheme="https"/></intent>';
      xml = xml.contains('<queries>')
          ? xml.replaceFirst('<queries>', '<queries>\n        $intent')
          : xml.replaceFirst(
              '</manifest>',
              '<queries>$intent</queries>\n</manifest>',
            );
    }
    return xml.replaceFirst(
      'android:label="careerpilot_ai"',
      'android:label="CareerPilot AI"',
    );
  });

  for (final path in [
    'android/app/build.gradle.kts',
    'android/app/build.gradle',
  ]) {
    if (File(path).existsSync()) {
      _edit(
        path,
        (g) => g.contains('maxOf(flutter.minSdkVersion')
            ? g
            : g.replaceFirst(
                'flutter.minSdkVersion',
                path.endsWith('.kts')
                    ? 'maxOf(flutter.minSdkVersion, 24)'
                    : 'Math.max(flutter.minSdkVersion, 24)',
              ),
      );
    }
  }
  stdout.writeln(
    '\nAndroid project ready. Next: flutter pub get && flutter run',
  );
}

void _edit(String path, String Function(String) change) {
  final file = File(path);
  file.writeAsStringSync(change(file.readAsStringSync()));
}
