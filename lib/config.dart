/// Build-time configuration. Pass values with `--dart-define`, e.g.
///   flutter run --dart-define=USE_MOCK=false --dart-define=API_URL=http://192.168.1.20:5015
///   flutter build appbundle --dart-define=USE_MOCK=false --dart-define=API_URL=https://api.example.com
abstract final class AppConfig {
  /// Runs the app on built-in demo data instead of the backend. On by default while the new design is
  /// being reviewed; pass `--dart-define=USE_MOCK=false` to talk to the real API.
  static const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: true);

  /// Backend base URL. The debug default works over USB after `adb reverse tcp:5015 tcp:5015`,
  /// which forwards the phone's localhost:5015 to the PC.
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:5015');

  /// Shown on the settings screen for account deletion requests (required by the stores).
  static const supportEmail = String.fromEnvironment('SUPPORT_EMAIL', defaultValue: 'support@yourcompany.com');

  /// Phone number for "Call integrator" on the critical alert screen. Leave empty to hide the button.
  static const supportPhone = String.fromEnvironment('SUPPORT_PHONE', defaultValue: '');

  static const appName = 'Home Notifier';
}
