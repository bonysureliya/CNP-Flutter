import '../api/api_client.dart' show ApiException;
import '../data/backend.dart';
import '../push/push_service.dart';
import 'auth_controller.dart';

class AuthService {
  AuthService(this._auth, this._backend, this._push);

  final AuthController _auth;
  final Backend _backend;
  final PushService _push;

  /// The temporary password just used to sign in, kept in memory only so the "choose your own password"
  /// step doesn't ask for it again. Null after an app restart; that screen then asks for it.
  String? temporaryPassword;

  Future<void> signIn(String email, String password) async {
    final res = await _backend.login(email, password);
    if (res.user.isIntegrator) {
      // Integrators use the admin panel; they have no homes to receive notifications for.
      throw ApiException(403, 'Integrator accounts cannot sign in to the app. Use the admin panel.');
    }
    temporaryPassword = res.mustChangePassword ? password : null;
    await _auth.saveSession(res);
  }

  Future<void> changePassword(String current, String next) async {
    final res = await _backend.changePassword(current, next);
    temporaryPassword = null;
    await _auth.saveSession(res);
  }

  /// Stops push to this phone, revokes the refresh token and forgets the session.
  Future<void> signOut() async {
    final session = _auth.session;
    temporaryPassword = null;
    if (session != null) {
      await _push.unregister();
      try {
        await _backend.logout(session.refreshToken);
      } catch (_) {
        // Signing out locally must always work, even offline.
      }
    }
    await _auth.clearSession();
  }
}
