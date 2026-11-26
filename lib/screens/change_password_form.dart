import 'package:material_ui/material_ui.dart';

import '../services.dart';
import '../theme.dart';
import '../util/password.dart';
import '../widgets/app_icons.dart';
import '../widgets/ui.dart';

class ChangePasswordForm extends StatefulWidget {
  const ChangePasswordForm({super.key, this.onDone});
  final VoidCallback? onDone;

  @override
  State<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<ChangePasswordForm> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final next = _next.text;
    final error = _current.text.isEmpty
        ? 'Enter your current password.'
        : passwordProblem(next) ?? (next != _confirm.text ? 'The new passwords do not match.' : null);
    setState(() => _error = error);
    if (error != null) return;

    setState(() => _busy = true);
    try {
      await authService.changePassword(_current.text, next);
      widget.onDone?.call();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LabeledField(
          label: 'Current password',
          icon: AppIcons.lockKey,
          controller: _current,
          obscure: true,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 18),
        LabeledField(
          label: 'New password',
          icon: AppIcons.lockKey,
          controller: _next,
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text('At least 8 characters, letters and numbers',
              style: TextStyle(fontSize: 13, color: context.palette.muted)),
        ),
        const SizedBox(height: 18),
        LabeledField(
          label: 'Confirm new password',
          icon: AppIcons.lockKey,
          controller: _confirm,
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) ...[const SizedBox(height: 16), ErrorText(_error!)],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy ? const ButtonSpinner() : const Text('Change password'),
        ),
      ]),
    );
  }
}
