import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../screens/notification_filter.dart';
import '../theme.dart';
import 'app_icons.dart';
import 'ui.dart';

/// Bottom sheet to filter the list. Returns the new filter, or null when dismissed.
Future<NotificationFilter?> showFilterSheet(
  BuildContext context, {
  required NotificationFilter initial,
  required List<String> sources,
  required int Function(NotificationFilter) countFor,
}) =>
    showModalBottomSheet<NotificationFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (_) => _FilterSheet(initial: initial, sources: sources, countFor: countFor),
    );

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, required this.sources, required this.countFor});
  final NotificationFilter initial;
  final List<String> sources;
  final int Function(NotificationFilter) countFor;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late NotificationFilter _f = widget.initial;

  void _togglePriority(Priority p) {
    final next = {..._f.priorities};
    next.contains(p) ? next.remove(p) : next.add(p);
    setState(() => _f = _f.copyWith(priorities: next));
  }

  bool _sourceOn(String s) => _f.sources.isEmpty || _f.sources.contains(s);

  void _toggleSource(String s) {
    final on = {...(_f.sources.isEmpty ? widget.sources : _f.sources)};
    on.contains(s) ? on.remove(s) : on.add(s);
    // Everything ticked is the same as no source filter.
    setState(() => _f = _f.copyWith(sources: on.length == widget.sources.length ? <String>{} : on));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final count = widget.countFor(_f);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 16, 4),
          child: Row(children: [
            Expanded(child: Text('Filter', style: titleStyle(context, size: 26))),
            TextButton(
              onPressed: _f.isDefault ? null : () => setState(() => _f = const NotificationFilter()),
              child: const Text('Reset'),
            ),
          ]),
        ),
        Flexible(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 4, 20, 8), children: [
            const SectionLabel('Priority', padding: EdgeInsets.fromLTRB(4, 12, 4, 10)),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.9,
              children: [
                for (final pr in Priority.values.reversed)
                  _PriorityTile(pr, selected: _f.priorities.contains(pr), onTap: () => _togglePriority(pr)),
              ],
            ),
            const SectionLabel('When', padding: EdgeInsets.fromLTRB(4, 24, 4, 10)),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: ShapeDecoration(color: p.surfaceAlt, shape: const StadiumBorder()),
              child: Row(children: [
                for (final r in TimeRange.values)
                  Expanded(
                    child: _Segment(
                      label: r.label,
                      selected: _f.range == r,
                      onTap: () => setState(() => _f = _f.copyWith(range: r)),
                    ),
                  ),
              ]),
            ),
            if (widget.sources.isNotEmpty) ...[
              const SectionLabel('Source', padding: EdgeInsets.fromLTRB(4, 24, 4, 10)),
              RowGroup(indent: 16, children: [
                for (final s in widget.sources)
                  ListRow(
                    label: s,
                    trailing: Icon(
                      _sourceOn(s) ? AppIcons.checkCircleFill : AppIcons.checkCircle,
                      size: 24,
                      color: _sourceOn(s) ? p.text : p.borderStrong,
                    ),
                    onTap: () => _toggleSource(s),
                  ),
              ]),
            ],
            const SizedBox(height: 16),
            RowGroup(indent: 16, children: [
              ListRow(
                label: 'Unread only',
                trailing: Switch(value: _f.unreadOnly, onChanged: (v) => setState(() => _f = _f.copyWith(unreadOnly: v))),
                onTap: () => setState(() => _f = _f.copyWith(unreadOnly: !_f.unreadOnly)),
              ),
            ]),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: FilledButton(
              onPressed: () => Navigator.pop(context, _f),
              child: Text(count == 1 ? 'Show 1 notification' : 'Show $count notifications'),
            ),
          ),
        ),
      ]),
    );
  }
}

class _PriorityTile extends StatelessWidget {
  const _PriorityTile(this.pr, {required this.selected, required this.onTap});
  final Priority pr;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.priorityTint(pr) : p.surface,
        shape: squircle(18, side: BorderSide(color: selected ? p.priority(pr) : p.border, width: selected ? 1.5 : 1)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(children: [
              Icon(priorityIcon(pr, fill: selected), size: 20, color: p.priority(pr)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(pr.label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text)),
              ),
              if (selected) Icon(AppIcons.check, size: 18, color: p.priority(pr)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.selectedFill : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 42,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? p.onSelectedFill : p.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
