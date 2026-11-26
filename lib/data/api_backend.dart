import '../api/api_client.dart';
import '../api/models.dart';
import 'backend.dart';

class ApiBackend implements Backend {
  ApiBackend(this._api);
  final ApiClient _api;

  @override
  Future<AuthResponse> login(String email, String password) async => AuthResponse.fromJson(
      await _api.postAnonymous('/api/v1/auth/login', {'email': email.trim(), 'password': password})
          as Map<String, dynamic>);

  @override
  Future<AuthResponse> changePassword(String currentPassword, String newPassword) async =>
      AuthResponse.fromJson(await _api.post('/api/v1/auth/change-password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      }) as Map<String, dynamic>);

  @override
  Future<void> logout(String refreshToken) => _api.post('/api/v1/auth/logout', {'refreshToken': refreshToken});

  @override
  Future<Me> me() async => Me.fromJson(await _api.get('/api/v1/me') as Map<String, dynamic>);

  @override
  Future<NotificationPage> notifications({String? homeId, String? before, int take = 30}) async {
    final params = {'take': '$take', 'homeId': ?homeId, 'before': ?before};
    final query = Uri(queryParameters: params).query;
    return NotificationPage.fromJson(await _api.get('/api/v1/notifications?$query') as Map<String, dynamic>);
  }

  @override
  Future<AppNotification> notification(String id) async =>
      AppNotification.fromJson(await _api.get('/api/v1/notifications/$id') as Map<String, dynamic>);

  // TODO(backend): GET /api/v1/notifications/unread-counts → {"<homeId>": n}
  @override
  Future<Map<String, int>> unreadCounts() async => const {};

  // TODO(backend): POST /api/v1/notifications/{id}/read, and send isRead in the notification DTO.
  @override
  Future<void> markRead(String id) async {}

  // TODO(backend): POST /api/v1/notifications/{id}/acknowledge, and send acknowledgedAt in the DTO.
  @override
  Future<void> acknowledge(String id) async {}

  @override
  Future<void> registerDevice({required String pushToken, required String platform, required String appVersion}) =>
      _api.post('/api/v1/devices', {'pushToken': pushToken, 'platform': platform, 'appVersion': appVersion});

  @override
  Future<void> unregisterDevice(String pushToken) =>
      _api.post('/api/v1/devices/unregister', {'pushToken': pushToken});

  @override
  Stream<AppNotification> get incoming => const Stream.empty();
}
