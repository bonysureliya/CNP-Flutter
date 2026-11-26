import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../services.dart';
import '../theme.dart';
import '../util/time.dart';
import '../widgets/app_icons.dart';
import '../widgets/ui.dart';

class NotificationDetailScreen extends StatefulWidget {
  const NotificationDetailScreen({super.key, required this.id});
  final String id;

  @override
  State<NotificationDetailScreen> createState() => _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  late Future<AppNotification> _future = _load();
  bool _acknowledging = false;

  Future<AppNotification> _load() async {
    final n = await backend.notification(widget.id);
    if (!n.isRead) backend.markRead(n.id).ignore();
    return n;
  }

  Future<void> _acknowledge() async {
    setState(() => _acknowledging = true);
    try {
      await backend.acknowledge(widget.id);
      if (mounted) setState(() => _future = _load());
    } finally {
      if (mounted) setState(() => _acknowledging = false);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/notifications');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder(
          future: _future,
          builder: (context, snap) {
            const header = Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(alignment: Alignment.centerLeft, child: AppBackButton()),
            );
            if (snap.connectionState != ConnectionState.done) {
              return const Column(children: [
                header,
                Expanded(child: Center(child: CircularProgressIndicator(strokeWidth: 2.5))),
              ]);
            }
            if (snap.hasError) {
              final err = snap.error;
              return Column(children: [
                header,
                Expanded(
                  child: Center(
                    child: MessageState(
                      icon: AppIcons.bellSlash,
                      title: err is ApiException && err.status == 404 ? 'No longer available' : "Couldn't load",
                      body: err is ApiException && err.status == 404
                          ? 'This notification was removed.'
                          : err.toString(),
                      action: OutlinedButton(
                        onPressed: () => setState(() => _future = _load()),
                        child: const Text('Try again'),
                      ),
                    ),
                  ),
                ),
              ]);
            }
            final n = snap.data!;
            return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
              const Align(alignment: Alignment.centerLeft, child: AppBackButton()),
              const SizedBox(height: 24),
              Row(children: [
                IconTile(
                  icon: sourceIcon(n.driverName, n.priority, fill: true),
                  color: p.priority(n.priority),
                  background: p.priorityTint(n.priority),
                  size: 60,
                ),
                const Spacer(),
                PriorityBadge(n.priority),
              ]),
              const SizedBox(height: 22),
              SelectableText(n.message, style: titleStyle(context, size: 27).copyWith(height: 1.22)),
              const SizedBox(height: 10),
              Text(dayAndTime(n.occurredAt), style: TextStyle(fontSize: 15, color: p.muted)),
              const SizedBox(height: 24),
              RowGroup(children: [
                ListRow(icon: AppIcons.house, label: 'Home', trailing: _Value(n.homeName)),
                ListRow(icon: AppIcons.broadcast, label: 'Source', trailing: _Value(n.driverName)),
                ListRow(icon: AppIcons.clock, label: 'Happened', trailing: _Value(fullDateTime(n.occurredAt))),
                if (n.priority == Priority.critical)
                  ListRow(
                    icon: n.isAcknowledged ? AppIcons.checkCircle : AppIcons.warningCircle,
                    iconColor: n.isAcknowledged ? p.success : p.danger,
                    label: 'Status',
                    trailing: _Value(n.isAcknowledged ? 'Acknowledged' : 'Waiting'),
                  ),
              ]),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: ShapeDecoration(color: p.surfaceAlt, shape: squircle(20)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(AppIcons.info, size: 20, color: p.muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'This app only shows alerts. To change devices, use the Crestron Home app or a touch panel.',
                      style: TextStyle(fontSize: 14, height: 1.45, color: p.textSecondary),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 28),
              if (n.needsAcknowledgement) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: p.danger, foregroundColor: Colors.white),
                  onPressed: _acknowledging ? null : _acknowledge,
                  icon: const Icon(AppIcons.checkFill, size: 20),
                  label: _acknowledging ? const ButtonSpinner() : const Text('Acknowledge'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton(onPressed: _back, child: const Text('Back to notifications')),
            ]);
          },
        ),
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 190),
        child: Text(text,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.palette.textSecondary)),
      );
}
