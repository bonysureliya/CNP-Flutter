import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../services.dart';
import '../theme.dart';
import '../util/password.dart';
import '../widgets/app_icons.dart';
import '../widgets/ui.dart';

/// Shown after the first sign-in with the temporary password the integrator issued.
class SetPasswordScreen extends StatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  State<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen> {
  final _temporary = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  /// Known when the user signed in moments ago; asked for again after an app restart.
  final String? _knownTemporary = authService.temporaryPassword;

  @override
  void dispose() {
    _temporary.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String get _current => _knownTemporary ?? _temporary.text;

  Future<void> _submit() async {
    final next = _next.text;
    final error = _current.isEmpty
        ? 'Enter the temporary password from your integrator.'
        : passwordProblem(next) ??
            (next == _current
                ? 'Choose a password different from the temporary one.'
                : next != _confirm.text
                    ? 'The two passwords do not match.'
                    : null);
    setState(() => _error = error);
    if (error != null) return;

    setState(() => _busy = true);
    try {
      await authService.changePassword(_current, next);
      // The router moves on once mustChangePassword is cleared.
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final next = _next.text;
    final strength = passwordStrength(next);
    final rules = [
      ('At least 8 characters, letters and numbers', next.isNotEmpty && passwordProblem(next) == null),
      ('Different from the temporary password', next.isNotEmpty && next != _current),
      ('Both entries match', next.isNotEmpty && next == _confirm.text),
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 32, 24, 24), children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconTile(icon: AppIcons.lockKeyFill, color: p.onAccent, background: p.accent, size: 64),
          ),
          const SizedBox(height: 28),
          Text('Choose your own password', style: titleStyle(context, size: 30)),
          const SizedBox(height: 10),
          Text(
            "Your integrator gave you a temporary one. Replace it so only you can open your home's alerts.",
            style: TextStyle(fontSize: 16, height: 1.45, color: p.muted),
          ),
          const SizedBox(height: 28),
          AutofillGroup(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_knownTemporary == null) ...[
                LabeledField(
                  label: 'Temporary password',
                  controller: _temporary,
                  icon: AppIcons.lockKey,
                  obscure: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
              ],
              LabeledField(
                label: 'New password',
                controller: _next,
                icon: AppIcons.lockKey,
                obscure: true,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              _StrengthMeter(strength),
              const SizedBox(height: 18),
              LabeledField(
                label: 'Confirm password',
                controller: _confirm,
                icon: AppIcons.lockKey,
                obscure: true,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Panel(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              for (final (i, r) in rules.indexed) ...[
                if (i > 0) const SizedBox(height: 12),
                Row(children: [
                  Icon(r.$2 ? AppIcons.checkCircleFill : AppIcons.checkCircle,
                      size: 20, color: r.$2 ? p.success : p.borderStrong),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(r.$1, style: TextStyle(fontSize: 14, color: r.$2 ? p.text : p.muted)),
                  ),
                ]),
              ],
            ]),
          ),
          if (_error != null) ...[const SizedBox(height: 16), ErrorText(_error!)],
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy ? const ButtonSpinner() : const Text('Save and continue'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : authService.signOut,
            style: TextButton.styleFrom(foregroundColor: p.muted, minimumSize: const Size.fromHeight(48)),
            child: const Text('Sign out'),
          ),
        ]),
      ),
    );
  }
}

class _StrengthMeter extends StatelessWidget {
  const _StrengthMeter(this.strength);
  final int strength;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (label, color) = switch (strength) {
      0 => ('', p.borderStrong),
      1 => ('Weak', p.danger),
      2 => ('Okay', p.priority(Priority.high)),
      _ => ('Strong', p.success),
    };
    return Row(children: [
      for (var i = 0; i < 4; i++) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 5,
            decoration: ShapeDecoration(color: i < strength ? color : p.border, shape: const StadiumBorder()),
          ),
        ),
      ],
      const SizedBox(width: 12),
      SizedBox(
        width: 52,
        child: Text(label, textAlign: TextAlign.right, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
      ),
    ]);
  }
}
