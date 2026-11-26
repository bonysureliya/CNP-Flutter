import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_icons.dart';

/// Squircle holding an icon, e.g. the tinted priority icon at the start of a notification.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.color, required this.background, this.size = 44});
  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(color: background, shape: squircle(size * 0.32)),
        child: Icon(icon, color: color, size: size * 0.5),
      );
}

/// Big page title with an optional line under it and an optional action on the right.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.trailing, this.leading});
  final String title;
  final Widget? subtitle;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (leading != null) ...[leading!, const SizedBox(height: 8)],
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(child: Text(title, style: titleStyle(context))),
            if (trailing != null) trailing!,
          ]),
          if (subtitle != null) ...[const SizedBox(height: 6), subtitle!],
        ]),
      );
}

/// Small heading above a group ("Today", "Alerts").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.padding = const EdgeInsets.fromLTRB(6, 24, 6, 10)});
  final String text;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Text(
          text,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.palette.muted, letterSpacing: -0.1),
        ),
      );
}

/// Rounded card. Optionally tappable.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.color,
    this.borderColor,
    this.radius = 24,
    this.onTap,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final content = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: squircle(radius),
        shadows: p.isDark ? null : [BoxShadow(color: p.shadow, blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: color ?? p.surface,
        shape: squircle(radius, side: BorderSide(color: borderColor ?? p.border)),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// Round 44×44 icon button.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  /// Filled with the accent, e.g. when filters are on.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? p.accent : p.surface,
        shape: CircleBorder(side: BorderSide(color: active ? p.accent : p.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(dimension: 44, child: Icon(icon, size: 21, color: active ? p.onAccent : p.text)),
        ),
      ),
    );
  }
}

/// Back arrow; goes to the list when there is nothing to pop (e.g. opened from a notification).
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key});

  @override
  Widget build(BuildContext context) => CircleIconButton(
        icon: AppIcons.caretLeft,
        tooltip: 'Back',
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/notifications');
          }
        },
      );
}

/// Grey bar at the top of a bottom sheet.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 36,
          height: 5,
          margin: const EdgeInsets.only(top: 10, bottom: 16),
          decoration: ShapeDecoration(color: context.palette.borderStrong, shape: const StadiumBorder()),
        ),
      );
}

/// Spinner sized for a button label.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: color ?? context.palette.muted));
}

/// Error message under a form.
class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(color: p.dangerSoft, shape: squircle(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(AppIcons.warningCircleFill, size: 20, color: p.danger),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: TextStyle(color: p.danger, fontSize: 14, height: 1.35))),
      ]),
    );
  }
}

/// Labelled text field: label above, 56 px field.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.obscure = false,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.focusNode,
    this.suffix,
    this.hint,
    this.icon,
  });

  final String label;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final Widget? suffix;
  final String? hint;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.textSecondary)),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscure,
        keyboardType: keyboardType,
        autofillHints: autofillHints,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        onChanged: onChanged,
        autocorrect: false,
        enableSuggestions: !obscure,
        style: TextStyle(fontSize: 16, color: p.text),
        decoration: InputDecoration(
          hintText: hint,
          suffixIcon: suffix,
          prefixIcon: icon == null ? null : Icon(icon, size: 20, color: p.muted),
        ),
      ),
    ]);
  }
}

/// Inverse pill used for filter chips and segmented controls.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.trailing,
    this.height = 40,
    this.expand = false,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;
  final String? trailing;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.onSelectedFill : p.text;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.selectedFill : p.surface,
        shape: StadiumBorder(side: BorderSide(color: selected ? p.selectedFill : p.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: selected ? fg : (iconColor ?? p.muted)),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: fg, letterSpacing: -0.1)),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                Text(trailing!,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: selected ? fg.withValues(alpha: 0.65) : p.muted)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// A settings-style row: icon, label, optional sub-line and trailing widget.
class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.label, this.icon, this.iconColor, this.sub, this.trailing, this.onTap, this.labelColor});
  final String label;
  final IconData? icon;
  final Color? iconColor;
  final String? sub;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            if (icon != null) ...[
              IconTile(icon: icon!, color: iconColor ?? p.text, background: p.surfaceAlt, size: 38),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: labelColor ?? p.text)),
                if (sub != null) ...[
                  const SizedBox(height: 2),
                  Text(sub!, style: TextStyle(fontSize: 13, color: p.muted, height: 1.3)),
                ],
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ]),
        ),
      ),
    );
  }
}

/// Rows inside one card, separated by hairlines.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children, this.indent = 68});
  final List<Widget> children;
  final double indent;

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: indent, endIndent: 0),
            children[i],
          ],
        ]),
      );
}

/// Grey chevron for tappable rows.
class Chevron extends StatelessWidget {
  const Chevron({super.key, this.value});
  final String? value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (value != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 170),
          child: Text(value!, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, color: p.muted)),
        ),
      const SizedBox(width: 6),
      Icon(AppIcons.caretRight, size: 16, color: p.muted),
    ]);
  }
}

/// Empty / error state.
class MessageState extends StatelessWidget {
  const MessageState({super.key, required this.icon, required this.title, required this.body, this.action});
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 64, 28, 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        IconTile(icon: icon, color: p.muted, background: p.surface, size: 72),
        const SizedBox(height: 18),
        Text(title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: p.text)),
        const SizedBox(height: 6),
        Text(body, textAlign: TextAlign.center, style: TextStyle(color: p.muted, height: 1.45, fontSize: 15)),
        if (action != null) ...[const SizedBox(height: 22), action!],
      ]),
    );
  }
}
