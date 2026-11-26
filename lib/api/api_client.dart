import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/auth_controller.dart';
import '../config.dart';
import 'models.dart';

class ApiException implements Exception {
  ApiException(this.status, this.message);
  final int status;
  final String message;

  @override
  String toString() => message;
}

/// HTTP client for the backend. Adds the access token and refreshes it when needed.
class ApiClient {
  ApiClient(this._auth, {http.Client? client}) : _http = client ?? http.Client();

  final AuthController _auth;
  final http.Client _http;
  Completer<bool>? _refreshing;

  static const _timeout = Duration(seconds: 20);
  static const _refreshMargin = Duration(seconds: 30);

  Future<dynamic> get(String path) => _request('GET', path);
  Future<dynamic> post(String path, [Object? body]) => _request('POST', path, body: body);

  /// Requests that must not send (or refresh) a token, e.g. login.
  Future<dynamic> postAnonymous(String path, Object body) => _send('POST', path, body: body);

  Future<dynamic> _request(String method, String path, {Object? body}) async {
    var session = _auth.session;
    if (session == null) throw ApiException(401, 'Not signed in.');

    if (session.accessTokenExpiresAt.difference(DateTime.now()) < _refreshMargin) {
      await _refresh();
      session = _auth.session;
      if (session == null) throw ApiException(401, 'Your session has expired. Please sign in again.');
    }

    try {
      return await _send(method, path, body: body, token: session.accessToken);
    } on ApiException catch (e) {
      if (e.status != 401) rethrow;
      // Token revoked or clock skew: refresh once and retry.
      if (!await _refresh()) throw ApiException(401, 'Your session has expired. Please sign in again.');
      return _send(method, path, body: body, token: _auth.session!.accessToken);
    }
  }

  /// Exchanges the refresh token for a new pair. Concurrent callers share one request.
  Future<bool> _refresh() {
    final pending = _refreshing;
    if (pending != null) return pending.future;
    final completer = _refreshing = Completer<bool>();
    () async {
      final session = _auth.session;
      if (session == null) return false;
      try {
        final json = await _send('POST', '/api/v1/auth/refresh', body: {'refreshToken': session.refreshToken});
        await _auth.saveSession(AuthResponse.fromJson(json as Map<String, dynamic>));
        return true;
      } on ApiException catch (e) {
        // Only a rejected token signs the user out; network errors keep the session for a later retry.
        if (e.status == 401) await _auth.clearSession();
        return false;
      }
    }()
        .then(completer.complete, onError: (_) => completer.complete(false))
        .whenComplete(() => _refreshing = null);
    return completer.future;
  }

  Future<dynamic> _send(String method, String path, {Object? body, String? token}) async {
    final request = http.Request(method, Uri.parse('${AppConfig.apiUrl}$path'))
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(request).timeout(_timeout));
    } catch (_) {
      throw ApiException(0, 'Cannot reach the server. Check your internet connection.');
    }

    if (res.statusCode == 204 || res.body.isEmpty) {
      if (res.statusCode >= 400) throw ApiException(res.statusCode, 'Request failed (${res.statusCode}).');
      return null;
    }

    dynamic json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      json = null;
    }

    if (res.statusCode >= 400) {
      String? message;
      if (json is Map<String, dynamic>) {
        final errors = json['errors'];
        if (errors is Map && errors.isNotEmpty) {
          final first = errors.values.first;
          if (first is List && first.isNotEmpty) message = first.first.toString();
        }
        message ??= json['title'] as String?;
      }
      throw ApiException(res.statusCode, message ?? 'Request failed (${res.statusCode}).');
    }
    return json;
  }
}
