import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/models.dart';

class Session {
  Session({
    required this.accessToken,
    required this.accessTokenExpiresAt,
    required this.refreshToken,
    required this.mustChangePassword,
    required this.user,
  });

  final String accessToken;
  final DateTime accessTokenExpiresAt;
  final String refreshToken;
  final bool mustChangePassword;
  final User user;
}

enum AuthStatus { loading, signedOut, signedIn }

/// Holds the signed-in session and persists it in the Android Keystore / iOS Keychain.
/// Sign-in, sign-out and password changes live in [AuthService] (they need the API client).
class AuthController extends ChangeNotifier {
  AuthController({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'session';

  bool _loaded = false;
  Session? _session;

  Session? get session => _session;
  AuthStatus get status => !_loaded
      ? AuthStatus.loading
      : _session == null
          ? AuthStatus.signedOut
          : AuthStatus.signedIn;
  bool get mustChangePassword => _session?.mustChangePassword ?? false;

  Future<void> load() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        _session = Session(
          accessToken: j['accessToken'] as String,
          accessTokenExpiresAt: DateTime.parse(j['accessTokenExpiresAt'] as String),
          refreshToken: j['refreshToken'] as String,
          mustChangePassword: j['mustChangePassword'] as bool,
          user: User.fromJson(j['user'] as Map<String, dynamic>),
        );
      }
    } catch (e) {
      debugPrint('Could not restore session: $e');
      _session = null;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> saveSession(AuthResponse r) async {
    _session = Session(
      accessToken: r.accessToken,
      accessTokenExpiresAt: r.accessTokenExpiresAt,
      refreshToken: r.refreshToken,
      mustChangePassword: r.mustChangePassword,
      user: r.user,
    );
    notifyListeners();
    await _storage.write(
      key: _key,
      value: jsonEncode({
        'accessToken': r.accessToken,
        'accessTokenExpiresAt': r.accessTokenExpiresAt.toIso8601String(),
        'refreshToken': r.refreshToken,
        'mustChangePassword': r.mustChangePassword,
        'user': r.user.toJson(),
      }),
    );
  }

  Future<void> clearSession() async {
    _session = null;
    notifyListeners();
    await _storage.delete(key: _key);
  }
}
