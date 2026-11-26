import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/models.dart';
import '../config.dart';
import '../services.dart';
import '../theme.dart';
import '../util/time.dart';
import '../widgets/app_icons.dart';
import '../widgets/ui.dart';

const _alertBg = Color(0xFF7A1611);
const _alertDeep = Color(0xFF8A1712);
const _alertSoft = Color(0xFFFFD9D5);

/// Full-screen red takeover for a critical alert, until someone acknowledges it. Same in light and dark.
class CriticalAlertScreen extends StatefulWidget {
  const CriticalAlertScreen({super.key, required this.id});
  final String id;

  @override
  State<CriticalAlertScreen> createState() => _CriticalAlertScreenState();
}

class _CriticalAlertScreenState extends State<CriticalAlertScreen> with SingleTickerProviderStateMixin {
  late final Future<AppNotification> _future = backend.notification(widget.id);
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/notifications');
    }
  }

  Future<void> _acknowledge() async {
    setState(() => _busy = true);
    try {
      await backend.acknowledge(widget.id);
      HapticFeedback.mediumImpact();
      if (mounted) _close();
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _call() async {
    await launchUrl(Uri(scheme: 'tel', path: AppConfig.supportPhone));
  }

  void _details() => context.pushReplacement('/notifications/${widget.id}');

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _alertBg,
        body: SafeArea(
          child: FutureBuilder(
            future: _future,
            builder: (context, snap) {
              final n = snap.data;
              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: ShapeDecoration(color: Colors.white.withValues(alpha: 0.12), shape: const StadiumBorder()),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(AppIcons.sirenFill, size: 16, color: Colors.white),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            n == null ? 'Critical alert' : 'Critical alert · ${n.homeName}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  const Spacer(),
                  Center(
                    child: _PulsingIcon(
                      animation: _pulse,
                      icon: sourceIcon(n?.driverName ?? '', Priority.critical, fill: true),
                    ),
                  ),
                  const SizedBox(height: 36),
                  if (n != null) ...[
                    Text(_headline(n),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.9, height: 1.1, color: Colors.white)),
                    const SizedBox(height: 14),
                    Text(n.message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 17, height: 1.45, color: _alertSoft)),
                    const SizedBox(height: 14),
                    Text('${n.driverName} · ${relativeTime(n.occurredAt)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.7))),
                  ] else if (snap.hasError)
                    const Text("Couldn't load this alert. Check the Crestron Home app.",
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: Colors.white)),
                  const Spacer(flex: 2),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _alertDeep,
                      disabledBackgroundColor: Colors.white.withValues(alpha: 0.6),
                      minimumSize: const Size.fromHeight(60),
                      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    onPressed: _busy || n == null ? null : _acknowledge,
                    icon: const Icon(AppIcons.checkFill, size: 20),
                    label: _busy ? const ButtonSpinner(color: _alertDeep) : const Text('Acknowledge'),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    if (AppConfig.supportPhone.isNotEmpty) ...[
                      Expanded(child: _OutlineOnRed(icon: AppIcons.phone, label: 'Call integrator', onTap: _call)),
                      const SizedBox(width: 10),
                    ],
                    Expanded(child: _OutlineOnRed(icon: AppIcons.info, label: 'Details', onTap: _details)),
                  ]),
                  if (snap.hasError) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: _close,
                      style: TextButton.styleFrom(foregroundColor: Colors.white),
                      child: const Text('Close'),
                    ),
                  ],
                ]),
              );
            },
          ),
        ),
      ),
    );
  }

  /// "Water leak in the kitchen" from "Water Leak · Kitchen".
  static String _headline(AppNotification n) {
    final parts = n.driverName.split(' · ');
    if (parts.length < 2) return n.driverName;
    final what = parts.first.trim();
    final where = parts.sublist(1).join(' ').trim().toLowerCase();
    return '${what[0].toUpperCase()}${what.substring(1).toLowerCase()} in the $where';
  }
}

class _PulsingIcon extends StatelessWidget {
  const _PulsingIcon({required this.animation, required this.icon});
  final Animation<double> animation;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 220,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            final t = animation.value;
            return Stack(alignment: Alignment.center, children: [
              for (final offset in [0.0, 0.5])
                Builder(builder: (_) {
                  final p = (t + offset) % 1.0;
                  return Container(
                    width: 116 + 104 * p,
                    height: 116 + 104 * p,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.14 * (1 - p)),
                    ),
                  );
                }),
              child!,
            ]);
          },
          child: Container(
            width: 116,
            height: 116,
            decoration: const ShapeDecoration(color: Colors.white, shape: CircleBorder()),
            child: Icon(icon, size: 54, color: _alertDeep),
          ),
        ),
      );
}

class _OutlineOnRed extends StatelessWidget {
  const _OutlineOnRed({required this.label, required this.onTap, required this.icon});
  final String label;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.white.withValues(alpha: 0.08),
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      );
}
