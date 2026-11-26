import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/models.dart';
import '../config.dart';
import '../prefs.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets/app_icons.dart';
import '../widgets/nav_shell.dart';
import '../widgets/ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  Me? _me;
  bool? _pushAllowed;
  String _version = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appPrefs.addListener(_onPrefs);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    appPrefs.removeListener(_onPrefs);
    super.dispose();
  }

  void _onPrefs() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPush();
  }

  Future<void> _load() async {
    _checkPush();
    PackageInfo.fromPlatform().then((i) => mounted ? setState(() => _version = '${i.version} (${i.buildNumber})') : null);
    try {
      final me = await backend.me();
      if (mounted) setState(() => _me = me);
    } catch (_) {}
  }

  Future<void> _checkPush() async {
    final allowed = await pushService.notificationsAllowed();
    if (mounted) setState(() => _pushAllowed = allowed);
  }

  Future<void> _confirmSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will stop receiving notifications on this phone.'),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: c.palette.text),
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: c.palette.danger),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      selectedHome.value = null;
      await authService.signOut();
    }
  }

  Future<void> _mail(String subject, [String body = '']) async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppConfig.supportEmail,
      query: 'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Email ${AppConfig.supportEmail}')));
    }
  }

  void _simulate(Priority p) {
    mockBackend?.simulate(p);
    if (p != Priority.critical || !appPrefs.fullScreenCritical) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${p.label} alert added to Notifications.')));
    }
  }

  String get _pushLabel {
    if (!pushService.isConfigured) return 'Not set up';
    return switch (_pushAllowed) { null => 'Checking…', true => 'On', false => 'Off' };
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final user = _me?.user ?? authController.session?.user;
    final name = user?.displayName ?? '';
    final initials =
        name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();
    final homes = _me?.homes;
    final bottom = MediaQuery.paddingOf(context).bottom + navBarClearance;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: EdgeInsets.only(bottom: bottom), children: [
          const PageHeader(title: 'Settings'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Profile
              Panel(
                radius: 28,
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(color: p.accent, shape: const CircleBorder()),
                    child: Text(initials.isEmpty ? '?' : initials,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.onAccent)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name,
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: p.text)),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (user?.fullName != null) user!.email,
                          if (homes != null) '${homes.length} ${homes.length == 1 ? 'home' : 'homes'}',
                        ].join(' · '),
                        style: TextStyle(fontSize: 14, color: p.muted),
                      ),
                    ]),
                  ),
                ]),
              ),

              const SectionLabel('Appearance'),
              _ThemePicker(value: appPrefs.themeMode, onChanged: appPrefs.setThemeMode),

              const SectionLabel('Alerts'),
              RowGroup(children: [
                ListRow(
                  icon: AppIcons.bellRinging,
                  label: 'Push notifications',
                  sub: 'Managed in phone settings',
                  trailing: Chevron(value: _pushLabel),
                  onTap: () => AppSettings.openAppSettings(type: AppSettingsType.notification),
                ),
                ListRow(
                  icon: AppIcons.siren,
                  iconColor: p.danger,
                  label: 'Full-screen critical alerts',
                  sub: 'Takes over the screen until acknowledged',
                  trailing: Switch(value: appPrefs.fullScreenCritical, onChanged: appPrefs.setFullScreenCritical),
                  onTap: () => appPrefs.setFullScreenCritical(!appPrefs.fullScreenCritical),
                ),
                ListRow(
                  icon: AppIcons.moon,
                  label: 'Quiet hours',
                  sub: 'No Low priority pop-ups 11 PM – 7 AM',
                  trailing: Switch(value: appPrefs.quietLowPriority, onChanged: appPrefs.setQuietLowPriority),
                  onTap: () => appPrefs.setQuietLowPriority(!appPrefs.quietLowPriority),
                ),
              ]),

              const SectionLabel('Account'),
              RowGroup(children: [
                ListRow(
                  icon: AppIcons.lockKey,
                  label: 'Change password',
                  trailing: const Chevron(),
                  onTap: () => context.push('/settings/change-password'),
                ),
                ListRow(
                  icon: AppIcons.envelopeSimple,
                  label: 'Contact support',
                  trailing: const Chevron(),
                  onTap: () => _mail('${AppConfig.appName} help'),
                ),
                ListRow(
                  icon: AppIcons.trash,
                  label: 'Request account deletion',
                  trailing: const Chevron(),
                  onTap: () => _mail('Account deletion request',
                      'Please delete my ${AppConfig.appName} account: ${authController.session?.user.email ?? ''}'),
                ),
              ]),

              if (AppConfig.useMock) ...[
                const SectionLabel('Demo'),
                Panel(
                  padding: const EdgeInsets.all(18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Icon(AppIcons.lightningFill, size: 18, color: p.link),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Simulate an alert from the Crestron driver',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: p.textSecondary)),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final pr in Priority.values.reversed)
                        PillButton(
                          label: pr.label,
                          icon: priorityIcon(pr, fill: true),
                          iconColor: p.priority(pr),
                          selected: false,
                          onTap: () => _simulate(pr),
                        ),
                    ]),
                  ]),
                ),
              ],

              const SectionLabel('About'),
              RowGroup(children: [
                ListRow(
                  icon: AppIcons.deviceMobile,
                  label: 'App version',
                  trailing: Text(_version.isEmpty ? '…' : _version, style: TextStyle(fontSize: 15, color: p.muted)),
                ),
                if (kDebugMode || AppConfig.useMock)
                  ListRow(
                    icon: AppIcons.cpu,
                    label: 'Server',
                    trailing: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 170),
                      child: Text(AppConfig.useMock ? 'Demo data' : AppConfig.apiUrl,
                          overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, color: p.muted)),
                    ),
                  ),
              ]),
              const SizedBox(height: 24),
              RowGroup(children: [
                ListRow(
                  icon: AppIcons.signOut,
                  iconColor: p.danger,
                  label: 'Sign out',
                  labelColor: p.danger,
                  onTap: _confirmSignOut,
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Light / Dark / System as three tiles.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.value, required this.onChanged});
  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  static const _options = [
    (ThemeMode.light, 'Light', AppIcons.sun, AppIcons.sunFill),
    (ThemeMode.dark, 'Dark', AppIcons.moon, AppIcons.moonFill),
    (ThemeMode.system, 'System', AppIcons.circleHalf, AppIcons.circleHalfFill),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(children: [
      for (final (i, o) in _options.indexed) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            button: true,
            selected: value == o.$1,
            label: '${o.$2} theme',
            excludeSemantics: true,
            child: Material(
              color: value == o.$1 ? p.selectedFill : p.surface,
              shape: squircle(22, side: BorderSide(color: value == o.$1 ? p.selectedFill : p.border)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onChanged(o.$1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Column(children: [
                    Icon(value == o.$1 ? o.$4 : o.$3, size: 26, color: value == o.$1 ? p.onSelectedFill : p.text),
                    const SizedBox(height: 8),
                    Text(o.$2,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: value == o.$1 ? p.onSelectedFill : p.text,
                        )),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}
