import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../services.dart';
import '../theme.dart';
import '../util/time.dart';
import '../widgets/app_icons.dart';
import '../widgets/nav_shell.dart';
import '../widgets/ui.dart';

/// Homes tab: every home this account gets alerts from, with its latest activity.
class HomesScreen extends StatefulWidget {
  const HomesScreen({super.key});

  @override
  State<HomesScreen> createState() => _HomesScreenState();
}

class _HomeSummary {
  _HomeSummary(this.home, this.unread, this.latest);
  final Home home;
  final int unread;
  final AppNotification? latest;
}

class _HomesScreenState extends State<HomesScreen> {
  List<_HomeSummary>? _homes;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
    pushService.received.addListener(_load);
  }

  @override
  void dispose() {
    pushService.received.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final me = await backend.me();
      final unread = await backend.unreadCounts();
      final latest = await Future.wait(me.homes.map((h) => backend.notifications(homeId: h.id, take: 1)));
      if (!mounted) return;
      setState(() {
        _homes = [
          for (final (i, h) in me.homes.indexed) _HomeSummary(h, unread[h.id] ?? 0, latest[i].items.firstOrNull),
        ];
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _open(String? homeId) {
    selectedHome.value = homeId;
    context.go('/notifications');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final homes = _homes;
    final bottom = MediaQuery.paddingOf(context).bottom + navBarClearance;
    final totalUnread = homes?.fold(0, (a, h) => a + h.unread) ?? 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: bottom),
            children: [
              PageHeader(
                title: 'Homes',
                subtitle: homes == null
                    ? null
                    : Text(
                        '${homes.length} ${homes.length == 1 ? 'home' : 'homes'}'
                        '${totalUnread > 0 ? ' · $totalUnread unread' : ''}',
                        style: TextStyle(fontSize: 15, color: p.muted),
                      ),
              ),
              if (homes == null && _error == null)
                const Padding(
                  padding: EdgeInsets.only(top: 120),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
                )
              else if (homes == null)
                MessageState(
                  icon: AppIcons.cloudSlash,
                  title: "Couldn't load your homes",
                  body: _error.toString(),
                  action: FilledButton(onPressed: _load, child: const Text('Try again')),
                )
              else if (homes.isEmpty)
                const MessageState(
                  icon: AppIcons.house,
                  title: 'No homes yet',
                  body: 'Your account is not linked to a home yet. Contact your integrator.',
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(children: [
                    for (final h in homes) ...[
                      _HomeCard(h, onTap: () => _open(h.home.id)),
                      const SizedBox(height: 14),
                    ],
                    if (homes.length > 1)
                      OutlinedButton.icon(
                        onPressed: () => _open(null),
                        icon: const Icon(AppIcons.buildings, size: 20),
                        label: const Text('See alerts from all homes'),
                      ),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeCard extends StatelessWidget {
  const _HomeCard(this.s, {required this.onTap});
  final _HomeSummary s;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final latest = s.latest;
    final attention = latest != null && latest.needsAcknowledgement;
    return Panel(
      onTap: onTap,
      radius: 28,
      padding: const EdgeInsets.all(18),
      borderColor: attention ? p.criticalBorder : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconTile(icon: AppIcons.houseFill, color: p.onAccent, background: p.accent, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.home.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: p.text)),
              const SizedBox(height: 3),
              Row(children: [
                Icon(AppIcons.mapPin, size: 14, color: p.muted),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(s.home.timeZone,
                      overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: p.muted)),
                ),
              ]),
            ]),
          ),
          Icon(AppIcons.caretRight, size: 18, color: p.muted),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _Stat(label: 'Unread', value: '${s.unread}', icon: AppIcons.bellRinging)),
          const SizedBox(width: 10),
          Expanded(
            child: _Stat(
              label: 'Last alert',
              value: latest == null ? 'None yet' : relativeTime(latest.occurredAt),
              icon: AppIcons.clock,
            ),
          ),
        ]),
        if (latest != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: ShapeDecoration(
              color: attention ? p.dangerSoft : p.surfaceAlt,
              shape: squircle(16),
            ),
            child: Row(children: [
              Icon(sourceIcon(latest.driverName, latest.priority, fill: true),
                  size: 18, color: p.priority(latest.priority)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  latest.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, height: 1.35, color: attention ? p.danger : p.textSecondary),
                ),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: ShapeDecoration(color: p.surfaceAlt, shape: squircle(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 14, color: p.muted),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.muted)),
        ]),
        const SizedBox(height: 4),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: p.text)),
      ]),
    );
  }
}
