import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../theme.dart';
import 'app_icons.dart';
import 'ui.dart';

/// What the user picked in the home switcher. [homeId] null = all homes together.
class HomeChoice {
  const HomeChoice(this.homeId);
  final String? homeId;
}

Future<HomeChoice?> showHomeSheet(
  BuildContext context, {
  required List<Home> homes,
  required String? currentId,
  required Map<String, int> unread,
}) =>
    showModalBottomSheet<HomeChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) {
        final total = unread.values.fold(0, (a, b) => a + b);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                child: Text('Show alerts from', style: titleStyle(context, size: 26)),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: RowGroup(children: [
                    _HomeRow(
                      icon: AppIcons.buildings,
                      name: 'All homes',
                      sub: '${homes.length} homes together',
                      unread: total,
                      current: currentId == null,
                      onTap: () => Navigator.pop(context, const HomeChoice(null)),
                    ),
                    for (final h in homes)
                      _HomeRow(
                        icon: AppIcons.house,
                        name: h.name,
                        sub: h.timeZone,
                        unread: unread[h.id] ?? 0,
                        current: h.id == currentId,
                        onTap: () => Navigator.pop(context, HomeChoice(h.id)),
                      ),
                  ]),
                ),
              ),
            ]),
          ),
        );
      },
    );

class _HomeRow extends StatelessWidget {
  const _HomeRow({
    required this.icon,
    required this.name,
    required this.sub,
    required this.unread,
    required this.current,
    required this.onTap,
  });
  final IconData icon;
  final String name;
  final String sub;
  final int unread;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      selected: current,
      child: ListRow(
        icon: icon,
        label: name,
        sub: unread > 0 ? '$sub · $unread unread' : sub,
        onTap: onTap,
        trailing: Icon(
          current ? AppIcons.checkCircleFill : AppIcons.checkCircle,
          size: 24,
          color: current ? p.text : p.borderStrong,
        ),
      ),
    );
  }
}
