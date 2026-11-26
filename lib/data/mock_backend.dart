import 'dart:async';

import '../api/api_client.dart' show ApiException;
import '../api/models.dart';
import '../auth/auth_controller.dart';
import 'backend.dart';

/// Demo data for reviewing the app without a server. State lives in memory and resets when the app restarts.
///
/// Sign in with any email and password. An email containing "new" (e.g. new@demo.com) walks through the
/// first-sign-in "choose your own password" step; one containing "integrator" is refused like on the real API.
class MockBackend implements Backend {
  MockBackend(this._auth) {
    _seed();
  }

  final AuthController _auth;
  final _incoming = StreamController<AppNotification>.broadcast();
  final List<AppNotification> _items = [];
  int _nextId = 1000;

  static const _latency = Duration(milliseconds: 350);

  static final _homes = [
    Home(id: 'home-shah', name: 'Shah Residence', timeZone: 'Asia/Kolkata'),
    Home(id: 'home-beach', name: 'Beach House', timeZone: 'Asia/Kolkata'),
    Home(id: 'home-office', name: 'Office · 4th Floor', timeZone: 'Asia/Kolkata'),
  ];

  @override
  Stream<AppNotification> get incoming => _incoming.stream;

  // ---------- auth ----------

  @override
  Future<AuthResponse> login(String email, String password) async {
    await Future<void>.delayed(_latency);
    final e = email.trim().toLowerCase();
    if (e.isEmpty || !e.contains('@')) throw ApiException(400, 'Enter a valid email address.');
    if (password.isEmpty) throw ApiException(400, 'Enter your password.');
    final role = e.contains('integrator') ? 'Integrator' : 'TenantUser';
    return _authResponse(User(
      id: 'user-demo',
      email: e,
      fullName: _nameFromEmail(e),
      role: role,
      tenantId: 'tenant-shah',
      mustChangePassword: e.contains('new'),
    ));
  }

  @override
  Future<AuthResponse> changePassword(String currentPassword, String newPassword) async {
    await Future<void>.delayed(_latency);
    if (currentPassword == newPassword) throw ApiException(400, 'Choose a password different from the current one.');
    final u = _user;
    return _authResponse(User(
      id: u.id,
      email: u.email,
      fullName: u.fullName,
      role: u.role,
      tenantId: u.tenantId,
      mustChangePassword: false,
    ));
  }

  @override
  Future<void> logout(String refreshToken) async {}

  // ---------- data ----------

  @override
  Future<Me> me() async {
    await Future<void>.delayed(_latency);
    return Me(user: _user, homes: _homes);
  }

  @override
  Future<NotificationPage> notifications({String? homeId, String? before, int take = 30}) async {
    await Future<void>.delayed(_latency);
    final all = _items.where((n) => homeId == null || n.homeId == homeId).toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    var start = 0;
    if (before != null) {
      final i = all.indexWhere((n) => n.id == before);
      start = i < 0 ? all.length : i + 1;
    }
    final page = all.skip(start).take(take).toList();
    final more = start + page.length < all.length;
    return NotificationPage(items: page, nextBefore: more && page.isNotEmpty ? page.last.id : null);
  }

  @override
  Future<AppNotification> notification(String id) async {
    await Future<void>.delayed(_latency);
    return _items.firstWhere((n) => n.id == id, orElse: () => throw ApiException(404, 'Not found.'));
  }

  @override
  Future<Map<String, int>> unreadCounts() async {
    final counts = <String, int>{};
    for (final n in _items.where((n) => !n.isRead)) {
      counts[n.homeId] = (counts[n.homeId] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Future<void> markRead(String id) async => _update(id, (n) => n.copyWith(isRead: true));

  @override
  Future<void> acknowledge(String id) async => _update(id, (n) => n.copyWith(isRead: true, isAcknowledged: true));

  @override
  Future<void> registerDevice({required String pushToken, required String platform, required String appVersion}) async {}

  @override
  Future<void> unregisterDevice(String pushToken) async {}

  // ---------- demo controls ----------

  /// Adds a fresh notification as if a Crestron driver had just sent it.
  void simulate(Priority priority) {
    final t = _templates[priority]!;
    final n = AppNotification(
      id: 'n${_nextId++}',
      homeId: _homes.first.id,
      homeName: _homes.first.name,
      driverName: t.$1,
      message: t.$2,
      priority: priority,
      occurredAt: DateTime.now(),
      isRead: false,
      isAcknowledged: priority != Priority.critical,
    );
    _items.add(n);
    _incoming.add(n);
  }

  static const _templates = {
    Priority.critical: ('Smoke Detector · Kitchen', 'Smoke detected in the kitchen. Exhaust fan switched on.'),
    Priority.high: ('Security · Garage', 'Garage door has been open for 15 minutes.'),
    Priority.normal: ('Security · Front Door', 'Front door unlocked with keypad code "Family".'),
    Priority.low: ('Shades · Living Room', 'Evening scene ran: shades closed.'),
  };

  // ---------- helpers ----------

  User get _user =>
      _auth.session?.user ??
      User(
        id: 'user-demo',
        email: 'rohan.shah@example.com',
        fullName: 'Rohan Shah',
        role: 'TenantUser',
        tenantId: 'tenant-shah',
        mustChangePassword: false,
      );

  AuthResponse _authResponse(User user) => AuthResponse(
        accessToken: 'mock-access-token',
        accessTokenExpiresAt: DateTime.now().add(const Duration(days: 365)),
        refreshToken: 'mock-refresh-token',
        mustChangePassword: user.mustChangePassword,
        user: user,
      );

  static String _nameFromEmail(String email) => email
      .split('@')
      .first
      .split(RegExp(r'[._-]+'))
      .where((p) => p.isNotEmpty)
      .map((p) => p[0].toUpperCase() + p.substring(1))
      .join(' ');

  void _update(String id, AppNotification Function(AppNotification) f) {
    final i = _items.indexWhere((n) => n.id == id);
    if (i >= 0) _items[i] = f(_items[i]);
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime ago(Duration d) => now.subtract(d);
    DateTime dayAt(int daysBack, int h, int m) => today.subtract(Duration(days: daysBack)).add(Duration(hours: h, minutes: m));

    void add(int home, String driver, String message, Priority p, DateTime at, {bool read = true, bool acked = true}) {
      final h = _homes[home];
      _items.add(AppNotification(
        id: 'n${_nextId++}',
        homeId: h.id,
        homeName: h.name,
        driverName: driver,
        message: message,
        priority: p,
        occurredAt: at,
        isRead: read,
        isAcknowledged: acked,
      ));
    }

    add(0, 'Water Leak · Kitchen', 'Water detected under the sink. Main valve closed automatically.', Priority.critical,
        ago(const Duration(minutes: 14)), read: false, acked: false);
    add(0, 'Praan Hive · Living Room', 'Air quality is poor — PM2.5 at 142 µg/m³. Purifier set to boost.',
        Priority.high, ago(const Duration(hours: 1, minutes: 40)), read: false);
    add(2, 'Lighting · Reception', 'All lights off — building closed.', Priority.normal,
        ago(const Duration(hours: 2, minutes: 10)), read: false);
    add(0, 'Security · Front Door', 'Front door unlocked with keypad code "Housekeeping".', Priority.normal,
        ago(const Duration(hours: 2, minutes: 50)));
    add(0, 'Security · System', 'Alarm armed (Away).', Priority.normal, dayAt(1, 22, 48));
    add(0, 'HVAC · Master Bedroom', 'Filter change due in 7 days.', Priority.low, dayAt(1, 18, 30));
    add(1, 'Praan Hive · Bedroom', 'Purifier filter life is below 10%. Order a replacement.', Priority.high,
        dayAt(2, 9, 5), read: false);
    add(2, 'Access · Main Gate', 'Visitor buzzed at the main gate.', Priority.normal, dayAt(2, 16, 20));
    add(1, 'Network · Processor', 'Processor restarted after a power cut.', Priority.low, dayAt(3, 4, 12));
    add(0, 'Shades · Living Room', 'Evening scene ran: shades closed.', Priority.low, dayAt(4, 19, 0));

    // Older history, enough to page through.
    const older = [
      ('Security · System', 'Alarm disarmed by Rohan.', Priority.normal),
      ('Praan Hive · Living Room', 'Air quality back to good — PM2.5 at 18 µg/m³.', Priority.low),
      ('Water Leak · Laundry', 'Leak sensor battery is low.', Priority.high),
      ('HVAC · Living Room', 'Temperature reached 24 °C.', Priority.low),
      ('Security · Front Door', 'Front door left unlocked for 10 minutes.', Priority.normal),
    ];
    for (var i = 0; i < 25; i++) {
      final o = older[i % older.length];
      add(i % 3, o.$1, o.$2, o.$3, dayAt(5 + i ~/ 2, 8 + (i * 5) % 12, (i * 17) % 60));
    }
  }
}
