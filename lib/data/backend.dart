import '../api/models.dart';

/// Everything the app asks of the server. [ApiBackend] talks to the real API; [MockBackend] serves demo data
/// so the design can be reviewed before the backend is wired up. Pick one with `--dart-define=USE_MOCK`.
abstract interface class Backend {
  Future<AuthResponse> login(String email, String password);
  Future<AuthResponse> changePassword(String currentPassword, String newPassword);
  Future<void> logout(String refreshToken);

  Future<Me> me();
  Future<NotificationPage> notifications({String? homeId, String? before, int take = 30});
  Future<AppNotification> notification(String id);

  /// Unread notifications per home id, for the home switcher. Empty when the server can't tell.
  Future<Map<String, int>> unreadCounts();
  Future<void> markRead(String id);
  Future<void> acknowledge(String id);

  Future<void> registerDevice({required String pushToken, required String platform, required String appVersion});
  Future<void> unregisterDevice(String pushToken);

  /// New notifications that arrive outside push (the demo's "Simulate alert"). Push has its own stream.
  Stream<AppNotification> get incoming;
}
