// Mirrors backend/src/CrestronPusher.Api/Contracts/Dtos.cs

enum Priority {
  low,
  normal,
  high,
  critical;

  static Priority parse(String? v) =>
      Priority.values.firstWhere((p) => p.name == v?.toLowerCase(), orElse: () => Priority.normal);

  String get label => name[0].toUpperCase() + name.substring(1);
}

class User {
  User({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.tenantId,
    required this.mustChangePassword,
  });

  final String id;
  final String email;
  final String? fullName;
  final String role;
  final String? tenantId;
  final bool mustChangePassword;

  bool get isIntegrator => role == 'Integrator';
  String get displayName => (fullName?.isNotEmpty ?? false) ? fullName! : email;

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as String,
        email: j['email'] as String,
        fullName: j['fullName'] as String?,
        role: j['role'] as String,
        tenantId: j['tenantId'] as String?,
        mustChangePassword: j['mustChangePassword'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'fullName': fullName,
        'role': role,
        'tenantId': tenantId,
        'mustChangePassword': mustChangePassword,
      };
}

class AuthResponse {
  AuthResponse({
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

  factory AuthResponse.fromJson(Map<String, dynamic> j) => AuthResponse(
        accessToken: j['accessToken'] as String,
        accessTokenExpiresAt: DateTime.parse(j['accessTokenExpiresAt'] as String),
        refreshToken: j['refreshToken'] as String,
        mustChangePassword: j['mustChangePassword'] as bool,
        user: User.fromJson(j['user'] as Map<String, dynamic>),
      );
}

class Home {
  Home({required this.id, required this.name, required this.timeZone});
  final String id;
  final String name;
  final String timeZone;

  factory Home.fromJson(Map<String, dynamic> j) =>
      Home(id: j['id'] as String, name: j['name'] as String, timeZone: j['timeZone'] as String);
}

class Me {
  Me({required this.user, required this.homes});
  final User user;
  final List<Home> homes;

  factory Me.fromJson(Map<String, dynamic> j) => Me(
        user: User.fromJson(j['user'] as Map<String, dynamic>),
        homes: (j['homes'] as List).map((h) => Home.fromJson(h as Map<String, dynamic>)).toList(),
      );
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.homeId,
    required this.homeName,
    required this.driverName,
    required this.message,
    required this.priority,
    required this.occurredAt,
    this.isRead = true,
    this.isAcknowledged = true,
  });

  final String id;
  final String homeId;
  final String homeName;
  final String driverName;
  final String message;
  final Priority priority;
  final DateTime occurredAt;

  /// Opened on any of the user's phones. The backend does not send this yet; until it does, items count as read.
  final bool isRead;

  /// A critical alert someone confirmed on the full-screen alert. Not sent by the backend yet either; until it
  /// is, items count as acknowledged so old alerts never take over the screen.
  final bool isAcknowledged;

  /// "Water Leak" for "Water Leak · Kitchen": drivers name events "<source> · <room>".
  String get source => driverName.split(' · ').first.trim();

  bool get needsAcknowledgement => priority == Priority.critical && !isAcknowledged;

  AppNotification copyWith({bool? isRead, bool? isAcknowledged}) => AppNotification(
        id: id,
        homeId: homeId,
        homeName: homeName,
        driverName: driverName,
        message: message,
        priority: priority,
        occurredAt: occurredAt,
        isRead: isRead ?? this.isRead,
        isAcknowledged: isAcknowledged ?? this.isAcknowledged,
      );

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        homeId: j['homeId'] as String,
        homeName: j['homeName'] as String,
        driverName: j['driverName'] as String,
        message: j['message'] as String,
        priority: Priority.parse(j['priority'] as String?),
        occurredAt: DateTime.parse(j['occurredAt'] as String).toLocal(),
        isRead: j['isRead'] as bool? ?? true,
        isAcknowledged: !j.containsKey('acknowledgedAt') || j['acknowledgedAt'] != null,
      );
}

class NotificationPage {
  NotificationPage({required this.items, required this.nextBefore});
  final List<AppNotification> items;
  final String? nextBefore;

  factory NotificationPage.fromJson(Map<String, dynamic> j) => NotificationPage(
        items: (j['items'] as List).map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList(),
        nextBefore: j['nextBefore'] as String?,
      );
}
