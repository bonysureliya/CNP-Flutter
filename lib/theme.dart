import 'package:material_ui/material_ui.dart';

import 'api/models.dart';
import 'widgets/app_icons.dart';

/// Every colour the UI uses, in a light and a dark set. Read it with `context.palette`.
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textSecondary,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.link,
    required this.success,
    required this.danger,
    required this.dangerSoft,
    required this.criticalCard,
    required this.criticalBorder,
    required this.selectedFill,
    required this.onSelectedFill,
    required this.shadow,
    required this.priorityColors,
    required this.priorityTints,
  });

  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textSecondary;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color link;
  final Color success;
  final Color danger;
  final Color dangerSoft;
  final Color criticalCard;
  final Color criticalBorder;

  /// Selected chip / segment: inverse of the page.
  final Color selectedFill;
  final Color onSelectedFill;
  final Color shadow;
  final Map<Priority, Color> priorityColors;
  final Map<Priority, Color> priorityTints;

  bool get isDark => brightness == Brightness.dark;
  Color priority(Priority p) => priorityColors[p]!;
  Color priorityTint(Priority p) => priorityTints[p]!;

  static const dark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF0C0D0F),
    surface: Color(0xFF16181C),
    surfaceAlt: Color(0xFF1E2126),
    border: Color(0xFF24272D),
    borderStrong: Color(0xFF33373E),
    text: Color(0xFFF2F3F5),
    textSecondary: Color(0xFFC7CBD1),
    muted: Color(0xFF9AA1AB),
    accent: Color(0xFFF4C76B),
    onAccent: Color(0xFF1C1507),
    accentSoft: Color(0xFF2B2416),
    link: Color(0xFFF4C76B),
    success: Color(0xFF4ADBB4),
    danger: Color(0xFFFF6B63),
    dangerSoft: Color(0xFF3A1614),
    criticalCard: Color(0xFF1F1314),
    criticalBorder: Color(0xFF4E2321),
    selectedFill: Color(0xFFF2F3F5),
    onSelectedFill: Color(0xFF0C0D0F),
    shadow: Color(0x00000000),
    priorityColors: {
      Priority.critical: Color(0xFFFF6B63),
      Priority.high: Color(0xFFFFA552),
      Priority.normal: Color(0xFF86AEFF),
      Priority.low: Color(0xFF9AA1AB),
    },
    priorityTints: {
      Priority.critical: Color(0xFF3A1614),
      Priority.high: Color(0xFF3A2414),
      Priority.normal: Color(0xFF1A2438),
      Priority.low: Color(0xFF23262B),
    },
  );

  static const light = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF4F4F1),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEFEFEB),
    border: Color(0xFFE6E6E1),
    borderStrong: Color(0xFFD5D5CF),
    text: Color(0xFF15171A),
    textSecondary: Color(0xFF3E444C),
    muted: Color(0xFF686F79),
    accent: Color(0xFFF4C76B),
    onAccent: Color(0xFF1C1507),
    accentSoft: Color(0xFFFBF0D8),
    link: Color(0xFF8A5A00),
    success: Color(0xFF0F7F62),
    danger: Color(0xFFC8322A),
    dangerSoft: Color(0xFFFDECEA),
    criticalCard: Color(0xFFFFF6F5),
    criticalBorder: Color(0xFFF3C9C4),
    selectedFill: Color(0xFF15171A),
    onSelectedFill: Color(0xFFFFFFFF),
    shadow: Color(0x0F1A1A14),
    priorityColors: {
      Priority.critical: Color(0xFFC8322A),
      Priority.high: Color(0xFFB45309),
      Priority.normal: Color(0xFF2F5FD0),
      Priority.low: Color(0xFF5F6670),
    },
    priorityTints: {
      Priority.critical: Color(0xFFFDECEA),
      Priority.high: Color(0xFFFDF0E1),
      Priority.normal: Color(0xFFE8EEFC),
      Priority.low: Color(0xFFEEEFF1),
    },
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) => t < 0.5 || other == null ? this : other;
}

extension PaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}

/// Floating navigation bar colours: always dark, in both themes.
abstract final class NavColors {
  static const bar = Color(0xFF17191D);
  static const icon = Color(0xFFA3A9B2);
  static const active = Color(0xFFF4C76B);
  static const onActive = Color(0xFF1C1507);
}

/// Smooth "squircle" corners used for cards, tiles and buttons.
OutlinedBorder squircle(double radius, {BorderSide side = BorderSide.none}) =>
    RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius), side: side);

/// Large page title, e.g. "Notifications".
TextStyle titleStyle(BuildContext context, {double size = 32}) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: -size * 0.025,
      height: 1.1,
      color: context.palette.text,
    );

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accent,
    onSecondary: p.onAccent,
    surface: p.bg,
    onSurface: p.text,
    onSurfaceVariant: p.muted,
    surfaceContainerHighest: p.surface,
    error: p.danger,
    onError: Colors.white,
    outline: p.borderStrong,
    outlineVariant: p.border,
  );
  final r14 = squircle(14);
  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [p],
    scaffoldBackgroundColor: p.bg,
    // No fontFamily: the platform's own (SF Pro on iOS, Roboto / the OEM font on Android).
    splashFactory: InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      foregroundColor: p.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: border(p.borderStrong),
      enabledBorder: border(p.border),
      focusedBorder: border(p.text, 1.5),
      errorBorder: border(p.danger),
      focusedErrorBorder: border(p.danger, 1.5),
      hintStyle: TextStyle(color: p.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        disabledBackgroundColor: p.surfaceAlt,
        disabledForegroundColor: p.muted,
        minimumSize: const Size.fromHeight(56),
        shape: squircle(18),
        elevation: 0,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.1),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        backgroundColor: p.surface,
        minimumSize: const Size.fromHeight(54),
        side: BorderSide(color: p.border),
        shape: squircle(18),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.link,
        shape: r14,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: const Color(0x8A000000),
      showDragHandle: false,
      shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: squircle(28),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.selectedFill,
      contentTextStyle: TextStyle(color: p.onSelectedFill, fontWeight: FontWeight.w500),
      behavior: SnackBarBehavior.floating,
      shape: squircle(16),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.onAccent : p.surface),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.accent : p.borderStrong),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.text),
  );
}

// ---------- notification helpers ----------

IconData priorityIcon(Priority p, {bool fill = false}) => switch (p) {
      Priority.critical => fill ? AppIcons.sirenFill : AppIcons.siren,
      Priority.high => fill ? AppIcons.warningFill : AppIcons.warning,
      Priority.normal => fill ? AppIcons.bellFill : AppIcons.bell,
      Priority.low => fill ? AppIcons.infoFill : AppIcons.info,
    };

/// An icon for what sent the event, guessed from the driver name; falls back to the priority's icon.
IconData sourceIcon(String driverName, Priority p, {bool fill = false}) {
  final s = driverName.toLowerCase();
  IconData pick(IconData regular, IconData filled) => fill ? filled : regular;
  if (s.contains('leak') || s.contains('water')) return pick(AppIcons.drop, AppIcons.dropFill);
  if (s.contains('smoke') || s.contains('fire')) return pick(AppIcons.fire, AppIcons.fireFill);
  if (s.contains('praan') || s.contains('air')) return pick(AppIcons.wind, AppIcons.windFill);
  if (s.contains('door') || s.contains('gate') || s.contains('access')) return pick(AppIcons.doorOpen, AppIcons.doorOpenFill);
  if (s.contains('garage')) return pick(AppIcons.garage, AppIcons.garageFill);
  if (s.contains('security') || s.contains('alarm')) return pick(AppIcons.shieldCheck, AppIcons.shieldCheckFill);
  if (s.contains('hvac') || s.contains('temp') || s.contains('thermostat')) {
    return pick(AppIcons.thermometerSimple, AppIcons.thermometerSimpleFill);
  }
  if (s.contains('light')) return pick(AppIcons.lightbulb, AppIcons.lightbulbFill);
  if (s.contains('shade') || s.contains('blind')) return pick(AppIcons.sunHorizon, AppIcons.sunHorizonFill);
  if (s.contains('network') || s.contains('processor')) return pick(AppIcons.cpu, AppIcons.cpuFill);
  return priorityIcon(p, fill: fill);
}

/// Pill such as "High priority" in the priority's colour.
class PriorityBadge extends StatelessWidget {
  const PriorityBadge(this.priority, {super.key});
  final Priority priority;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: ShapeDecoration(color: p.priorityTint(priority), shape: const StadiumBorder()),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(priorityIcon(priority, fill: true), size: 15, color: p.priority(priority)),
        const SizedBox(width: 6),
        Text(
          '${priority.label} priority',
          style: TextStyle(color: p.priority(priority), fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ]),
    );
  }
}
