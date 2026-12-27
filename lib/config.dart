/// Public Firebase settings, passed with --dart-define-from-file=config/firebase.json.
/// Secret keys (Gemini, PayPal) never go in the app; they live on the server.
class AppConfig {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const googleWebClientId = String.fromEnvironment(
    'FIREBASE_WEB_CLIENT_ID',
  );
  static const apiUrl = String.fromEnvironment('API_URL');

  static bool get hasFirebase =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      projectId.isNotEmpty &&
      apiUrl.isNotEmpty;
}
