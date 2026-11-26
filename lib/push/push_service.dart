import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../api/models.dart' as models;
import '../data/backend.dart';
import '../firebase_options.dart';
import '../prefs.dart';
import '../theme.dart' show AppPalette;

enum PushStatus { registered, denied, notConfigured, error }

/// Android channels; ids must match FcmPushProvider.ChannelFor on the backend.
const _channels = [
  AndroidNotificationChannel('critical', 'Critical alerts',
      description: 'Alarms and safety events', importance: Importance.max),
  AndroidNotificationChannel('high', 'Important', importance: Importance.high),
  AndroidNotificationChannel('default', 'General', importance: Importance.defaultImportance),
  AndroidNotificationChannel('low', 'Low priority', importance: Importance.low, playSound: false),
];

/// Firebase Cloud Messaging: permission, token registration with the backend,
/// showing notifications while the app is open, and opening the tapped notification.
class PushService {
  PushService({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final _local = FlutterLocalNotificationsPlugin();
  static const _tokenKey = 'push.token';

  late Backend _backend;
  bool _firebaseReady = false;
  StreamSubscription<String>? _tokenSub;

  /// Fires when a notification arrives while the app is open, so lists can refresh.
  final received = ValueNotifier<int>(0);

  /// Fires with a notification id when a critical alert arrives while the app is open.
  final _criticalReceived = StreamController<String>.broadcast();
  Stream<String> get criticalReceived => _criticalReceived.stream;

  /// Fires with a notification id when the user taps a notification.
  final _openRequests = StreamController<String>.broadcast();
  Stream<String> get openRequests => _openRequests.stream;

  /// Notification tapped before the UI was ready (cold start); consumed by the list screen.
  String? pendingOpenId;

  bool get isConfigured => _firebaseReady;

  /// Call once before runApp. Never throws: without Firebase the app still works, just without push.
  Future<void> init(Backend backend) async {
    _backend = backend;
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _firebaseReady = true;
    } catch (e) {
      debugPrint('Push disabled: $e');
    }

    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_notify'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => _open(r.payload),
    );
    final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    for (final c in _channels) {
      await android?.createNotificationChannel(c);
    }
    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) _open(launch!.notificationResponse?.payload);

    if (!_firebaseReady) return;
    final messaging = FirebaseMessaging.instance;

    // iOS shows banners itself while the app is open; on Android we show them via local notifications.
    await messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((m) => _open(m.data['notificationId'] as String?));
    final initial = await messaging.getInitialMessage();
    if (initial != null) _open(initial.data['notificationId'] as String?);
  }

  /// Asks for permission (once) and registers this phone's token with the backend. Safe to call on every launch.
  Future<PushStatus> register() async {
    if (!_firebaseReady) return PushStatus.notConfigured;
    final messaging = FirebaseMessaging.instance;
    try {
      final settings = await messaging.requestPermission(alert: true, badge: true, sound: true);
      if (settings.authorizationStatus == AuthorizationStatus.denied) return PushStatus.denied;

      // getToken/onTokenRefresh are deprecated in favour of register()/onRegistered, which return a Firebase
      // Installation ID for FCM "direct send". The backend's Firebase Admin SDK targets classic registration
      // tokens, so keep these until both sides move to installation IDs together.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token == null) return PushStatus.error;
      await _sendToken(token);

      // ignore: deprecated_member_use
      _tokenSub ??= messaging.onTokenRefresh.listen((t) => _sendToken(t).catchError((Object e) {
            debugPrint('Token refresh registration failed: $e');
          }));
      return PushStatus.registered;
    } catch (e) {
      debugPrint('Push registration failed: $e');
      return PushStatus.error;
    }
  }

  Future<bool> notificationsAllowed() async {
    if (!_firebaseReady) return false;
    final s = await FirebaseMessaging.instance.getNotificationSettings();
    return s.authorizationStatus == AuthorizationStatus.authorized ||
        s.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// Stops this phone receiving the signed-in user's notifications. Call before signing out.
  Future<void> unregister() async {
    await _tokenSub?.cancel();
    _tokenSub = null;
    final token = await _storage.read(key: _tokenKey);
    if (token == null) return;
    try {
      await _backend.unregisterDevice(token);
    } catch (_) {
      // Best effort: the backend also drops tokens Firebase reports as invalid.
    }
    await _storage.delete(key: _tokenKey);
  }

  Future<void> _sendToken(String token) async {
    final info = await PackageInfo.fromPlatform();
    await _backend.registerDevice(
      pushToken: token,
      platform: Platform.isIOS ? 'Ios' : 'Android',
      appVersion: '${info.version}+${info.buildNumber}',
    );
    await _storage.write(key: _tokenKey, value: token);
  }

  void _onForegroundMessage(RemoteMessage m) {
    received.value++;
    final priority = models.Priority.parse(m.data['priority'] as String?);
    final id = m.data['notificationId'] as String?;
    if (priority == models.Priority.critical && id != null && id.isNotEmpty) _criticalReceived.add(id);
    if (priority == models.Priority.low && appPrefs.quietLowPriority && appPrefs.isQuietTime(DateTime.now())) return;
    final n = m.notification;
    if (n == null || !Platform.isAndroid) return;
    final channelId = n.android?.channelId ?? 'default';
    final channel = _channels.firstWhere((c) => c.id == channelId, orElse: () => _channels[2]);
    final color = AppPalette.light.priority(priority);
    _local.show(
      id: m.hashCode,
      title: n.title,
      body: n.body,
      payload: m.data['notificationId'] as String?,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: channel.importance,
          priority: channel.importance == Importance.max || channel.importance == Importance.high
              ? Priority.high
              : Priority.defaultPriority,
          icon: 'ic_stat_notify',
          color: color,
          styleInformation: BigTextStyleInformation(n.body ?? ''),
          category: channel.id == 'critical' ? AndroidNotificationCategory.alarm : null,
        ),
      ),
    );
  }

  void _open(String? notificationId) {
    if (notificationId == null || notificationId.isEmpty) return;
    pendingOpenId = notificationId;
    _openRequests.add(notificationId);
  }
}
