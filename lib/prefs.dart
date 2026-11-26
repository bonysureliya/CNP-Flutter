import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

/// On-device preferences (not synced to the server).
class AppPrefs extends ChangeNotifier {
  AppPrefs({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;

  static const _criticalKey = 'prefs.fullScreenCritical';
  static const _quietKey = 'prefs.quietLowPriority';
  static const _themeKey = 'prefs.themeMode';

  bool _fullScreenCritical = true;
  bool _quietLowPriority = false;
  ThemeMode _themeMode = ThemeMode.system;

  /// Open critical alerts as a full-screen takeover while the app is open.
  bool get fullScreenCritical => _fullScreenCritical;

  /// Don't pop up Low priority banners while the app is open between 11 PM and 7 AM.
  bool get quietLowPriority => _quietLowPriority;

  /// Light, dark, or follow the phone.
  ThemeMode get themeMode => _themeMode;

  static const quietStartHour = 23;
  static const quietEndHour = 7;

  bool isQuietTime(DateTime t) => t.hour >= quietStartHour || t.hour < quietEndHour;

  Future<void> load() async {
    try {
      _fullScreenCritical = (await _storage.read(key: _criticalKey)) != 'false';
      _quietLowPriority = (await _storage.read(key: _quietKey)) == 'true';
      final theme = await _storage.read(key: _themeKey);
      _themeMode = ThemeMode.values.firstWhere((m) => m.name == theme, orElse: () => ThemeMode.system);
    } catch (e) {
      debugPrint('Could not read preferences: $e');
    }
    notifyListeners();
  }

  Future<void> setFullScreenCritical(bool v) async {
    _fullScreenCritical = v;
    notifyListeners();
    await _storage.write(key: _criticalKey, value: '$v');
  }

  Future<void> setQuietLowPriority(bool v) async {
    _quietLowPriority = v;
    notifyListeners();
    await _storage.write(key: _quietKey, value: '$v');
  }

  Future<void> setThemeMode(ThemeMode m) async {
    _themeMode = m;
    notifyListeners();
    await _storage.write(key: _themeKey, value: m.name);
  }
}

final appPrefs = AppPrefs();
