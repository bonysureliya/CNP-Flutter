import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../prefs.dart';
import '../services.dart';
import '../theme.dart';
import '../util/time.dart';
import '../widgets/app_icons.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/home_sheet.dart';
import '../widgets/nav_shell.dart';
import '../widgets/ui.dart';
import 'notification_filter.dart';

/// Notifications tab. Also owns push setup, since it is the root of the signed-in area.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> with WidgetsBindingObserver {
  final _scroll = ScrollController();
  final _subs = <StreamSubscription<Object>>[];

  /// Critical alerts already shown full screen this session, so one is never shown twice.
  static final _alertsShown = <String>{};

  List<Home> _homes = [];
  Map<String, int> _unread = const {};
  String? _loadedHome;
  final List<AppNotification> _items = [];
  String? _nextBefore;
  bool _loading = true;
  bool _loadingMore = false;
  bool _alertOpen = false;
  Object? _error;
  NotificationFilter _filter = const NotificationFilter();

  String? get _homeId => selectedHome.value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    pushService.received.addListener(_refresh);
    selectedHome.addListener(_onHomeChanged);
    _subs
      ..add(pushService.openRequests.listen(_openById))
      ..add(pushService.criticalReceived.listen(_showAlert))
      ..add(backend.incoming.listen(_onIncoming));

    pushService.register();
    _loadHomes();
    _refresh(checkAlerts: true);

    // A notification tapped while the app was closed.
    final pending = pushService.pendingOpenId;
    if (pending != null) WidgetsBinding.instance.addPostFrameCallback((_) => _openById(pending));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pushService.received.removeListener(_refresh);
    selectedHome.removeListener(_onHomeChanged);
    for (final s in _subs) {
      s.cancel();
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh(checkAlerts: true);
      pushService.register(); // picks up a permission granted in system settings
    }
  }

  // ---------- data ----------

  void _onScroll() {
    if (_scroll.position.extentAfter < 400) _loadMore();
  }

  void _onHomeChanged() {
    if (_homeId == _loadedHome) return;
    setState(() => _loading = true);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _refresh();
  }

  Future<void> _loadHomes() async {
    try {
      final me = await backend.me();
      if (mounted) setState(() => _homes = me.homes);
    } catch (_) {
      // Non-critical: only used for the home switcher.
    }
  }

  Future<void> _refresh({bool checkAlerts = false}) async {
    final home = _homeId;
    try {
      final results = await Future.wait([backend.notifications(homeId: home), backend.unreadCounts()]);
      final page = results[0] as NotificationPage;
      if (!mounted || home != _homeId) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.items);
        _loadedHome = home;
        _nextBefore = page.nextBefore;
        _unread = results[1] as Map<String, int>;
        _error = null;
        _loading = false;
      });
      if (checkAlerts) _showPendingAlert();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    final before = _nextBefore;
    if (before == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await backend.notifications(homeId: _homeId, before: before);
      if (mounted) {
        setState(() {
          _items.addAll(page.items);
          _nextBefore = page.nextBefore;
        });
      }
    } catch (_) {
      // Keep what we have; the user can scroll again to retry.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  // ---------- opening ----------

  void _onIncoming(AppNotification n) {
    _refresh();
    if (n.needsAcknowledgement) _showAlert(n.id);
  }

  Iterable<AppNotification> get _awaitingAck => _items.where((n) => n.needsAcknowledgement);

  /// Takes over the screen with the newest critical alert nobody has acknowledged (from the last day).
  void _showPendingAlert() {
    final pending = _awaitingAck.where(
        (n) => !_alertsShown.contains(n.id) && DateTime.now().difference(n.occurredAt).inHours < 24);
    if (pending.isNotEmpty) _showAlert(pending.first.id);
  }

  Future<void> _showAlert(String id) async {
    if (!mounted || _alertOpen || !appPrefs.fullScreenCritical || _alertsShown.contains(id)) return;
    _alertsShown.add(id);
    _alertOpen = true;
    await context.push('/alert/$id');
    _alertOpen = false;
    _refresh();
  }

  Future<void> _openById(String id) async {
    pushService.pendingOpenId = null;
    if (!mounted) return;
    try {
      final n = await backend.notification(id);
      if (mounted) await _open(n);
    } catch (_) {
      if (mounted) await context.push('/notifications/$id');
      _refresh();
    }
  }

  Future<void> _open(AppNotification n) async {
    if (n.needsAcknowledgement && appPrefs.fullScreenCritical) {
      _alertsShown.add(n.id);
      await context.push('/alert/${n.id}');
    } else {
      final i = _items.indexWhere((x) => x.id == n.id);
      if (i >= 0 && !_items[i].isRead) setState(() => _items[i] = _items[i].copyWith(isRead: true));
      await context.push('/notifications/${n.id}');
    }
    _refresh();
  }

  // ---------- filters ----------

  List<AppNotification> get _visible {
    final now = DateTime.now();
    return _items.where((n) => _filter.matches(n, now: now)).toList();
  }

  List<String> get _sources => (_items.map((n) => n.source).toSet().toList())..sort();

  Future<void> _openFilters() async {
    final now = DateTime.now();
    final f = await showFilterSheet(
      context,
      initial: _filter,
      sources: _sources,
      countFor: (f) => _items.where((n) => f.matches(n, now: now)).length,
    );
    if (f != null && mounted) setState(() => _filter = f);
  }

  void _setQuickPriority(Priority? p) =>
      setState(() => _filter = _filter.copyWith(priorities: p == null ? <Priority>{} : {p}));

  Future<void> _openHomes() async {
    final choice = await showHomeSheet(context, homes: _homes, currentId: _homeId, unread: _unread);
    if (choice != null) selectedHome.value = choice.homeId;
  }

  String get _homeTitle {
    if (_homeId == null) return _homes.length == 1 ? _homes.first.name : 'All homes';
    return _homes.where((h) => h.id == _homeId).firstOrNull?.name ?? 'Home';
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + navBarClearance;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _header()),
              SliverToBoxAdapter(child: _chips()),
              ..._content(bottom),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final p = context.palette;
    final unreadHere = _items.where((n) => !n.isRead).length;
    return PageHeader(
      title: 'Notifications',
      trailing: CircleIconButton(
        icon: AppIcons.slidersHorizontal,
        tooltip: 'Filters',
        active: _filter.hasMoreThanPriority,
        onPressed: _openFilters,
      ),
      subtitle: Row(children: [
        Flexible(
          child: Material(
            color: p.surface,
            shape: StadiumBorder(side: BorderSide(color: p.border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _homes.length > 1 ? _openHomes : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(AppIcons.houseFill, size: 16, color: p.text),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(_homeTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                  ),
                  if (_homes.length > 1) ...[
                    const SizedBox(width: 6),
                    Icon(AppIcons.caretDown, size: 14, color: p.muted),
                  ],
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(unreadHere == 0 ? 'All caught up' : '$unreadHere unread',
            style: TextStyle(fontSize: 14, color: p.muted)),
      ]),
    );
  }

  Widget _chips() {
    final p = context.palette;
    final counts = <Priority, int>{};
    for (final n in _items) {
      counts[n.priority] = (counts[n.priority] ?? 0) + 1;
    }
    final selected = _filter.priorities.length == 1 ? _filter.priorities.first : null;
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        children: [
          PillButton(
            label: 'All',
            trailing: '${_items.length}',
            selected: _filter.priorities.isEmpty,
            onTap: () => _setQuickPriority(null),
          ),
          for (final pr in Priority.values.reversed)
            if ((counts[pr] ?? 0) > 0) ...[
              const SizedBox(width: 8),
              PillButton(
                label: pr.label,
                trailing: '${counts[pr]}',
                icon: priorityIcon(pr, fill: true),
                iconColor: p.priority(pr),
                selected: selected == pr,
                onTap: () => _setQuickPriority(selected == pr ? null : pr),
              ),
            ],
        ],
      ),
    );
  }

  List<Widget> _content(double bottom) {
    final pad = EdgeInsets.fromLTRB(16, 0, 16, bottom);
    if (_loading) {
      return const [
        SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator(strokeWidth: 2.5))),
      ];
    }
    if (_error != null && _items.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MessageState(
            icon: AppIcons.cloudSlash,
            title: "Couldn't load notifications",
            body: _error.toString(),
            action: FilledButton(
              onPressed: () {
                setState(() => _loading = true);
                _refresh();
              },
              child: const Text('Try again'),
            ),
          ),
        ),
      ];
    }

    final visible = _visible;
    if (_items.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MessageState(
            icon: AppIcons.bellSlash,
            title: 'No notifications yet',
            body: _homes.isEmpty
                ? 'Your account is not linked to a home yet. Contact your integrator.'
                : 'Alerts from your home will appear here.',
          ),
        ),
      ];
    }
    if (visible.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MessageState(
            icon: AppIcons.funnelSimple,
            title: 'Nothing matches',
            body: 'Try a wider time range or another priority.',
            action: OutlinedButton(
              onPressed: () => setState(() => _filter = const NotificationFilter()),
              child: const Text('Clear filters'),
            ),
          ),
        ),
      ];
    }

    // Group by day, each day in one card.
    final groups = <(String, List<AppNotification>)>[];
    for (final n in visible) {
      final g = dayGroupLabel(n.occurredAt);
      if (groups.isEmpty || groups.last.$1 != g) groups.add((g, []));
      groups.last.$2.add(n);
    }
    final showHome = _homeId == null && _homes.length > 1;
    final awaiting = _awaitingAck.toList();

    return [
      SliverPadding(
        padding: pad,
        sliver: SliverList.list(children: [
          if (awaiting.isNotEmpty) ...[
            const SizedBox(height: 8),
            _AttentionCard(count: awaiting.length, first: awaiting.first, onTap: () => _open(awaiting.first)),
          ],
          for (final (label, items) in groups) ...[
            SectionLabel(label),
            Panel(
              child: Column(children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const Divider(indent: 74),
                  _NotificationRow(items[i], showHome: showHome, onTap: () => _open(items[i])),
                ],
              ]),
            ),
          ],
          if (_loadingMore)
            const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5))),
        ]),
      ),
    ];
  }
}

/// Red card at the top while a critical alert waits for acknowledgement.
class _AttentionCard extends StatelessWidget {
  const _AttentionCard({required this.count, required this.first, required this.onTap});
  final int count;
  final AppNotification first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Panel(
      color: p.danger,
      borderColor: p.danger,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        IconTile(
          icon: sourceIcon(first.driverName, first.priority, fill: true),
          color: p.danger,
          background: Colors.white,
          size: 46,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              count == 1 ? 'Needs your attention' : '$count alerts need your attention',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.2),
            ),
            const SizedBox(height: 3),
            Text(
              first.message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 14),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        const Icon(AppIcons.arrowRight, color: Colors.white, size: 20),
      ]),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow(this.n, {required this.showHome, required this.onTap});
  final AppNotification n;
  final bool showHome;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final unread = !n.isRead;
    final color = p.priority(n.priority);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(
            icon: sourceIcon(n.driverName, n.priority, fill: unread),
            color: color,
            background: p.priorityTint(n.priority),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Text(
                    showHome ? '${n.driverName} · ${n.homeName}' : n.driverName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.muted),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  clockTime(n.occurredAt),
                  style: TextStyle(
                    fontSize: 13,
                    color: unread ? p.text : p.muted,
                    fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ]),
              const SizedBox(height: 4),
              Text(
                n.message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15.5,
                  height: 1.35,
                  letterSpacing: -0.1,
                  fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                  color: unread ? p.text : p.textSecondary,
                ),
              ),
              if (n.needsAcknowledgement) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: ShapeDecoration(color: p.dangerSoft, shape: const StadiumBorder()),
                  child: Text('Tap to acknowledge',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.danger)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
