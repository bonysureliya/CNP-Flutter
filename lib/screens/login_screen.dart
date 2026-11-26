import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets/app_icons.dart';
import '../widgets/ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  String? _error;
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await authService.signIn(_email.text, _password.text);
      // The router redirects once the session is saved.
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _contact() async {
    final uri = Uri(scheme: 'mailto', path: AppConfig.supportEmail);
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Email ${AppConfig.supportEmail}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconTile(icon: AppIcons.bellRingingFill, color: p.onAccent, background: p.accent, size: 64),
                    ),
                    const SizedBox(height: 28),
                    Text('Welcome home', style: titleStyle(context, size: 34)),
                    const SizedBox(height: 10),
                    Text(
                      'Sign in to get alerts from your Crestron home the moment they happen.',
                      style: TextStyle(fontSize: 16, height: 1.45, color: p.muted),
                    ),
                    if (AppConfig.useMock) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: ShapeDecoration(color: p.accentSoft, shape: squircle(16)),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Icon(AppIcons.lightningFill, size: 18, color: p.link),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Demo mode: any email and password work. Use an email containing “new” to try the first sign-in.',
                              style: TextStyle(fontSize: 13, height: 1.4, color: p.textSecondary),
                            ),
                          ),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 32),
                    AutofillGroup(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        LabeledField(
                          label: 'Email',
                          controller: _email,
                          icon: AppIcons.envelopeSimple,
                          hint: 'you@example.com',
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email, AutofillHints.username],
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _passwordFocus.requestFocus(),
                        ),
                        const SizedBox(height: 18),
                        LabeledField(
                          label: 'Password',
                          controller: _password,
                          focusNode: _passwordFocus,
                          icon: AppIcons.lockKey,
                          obscure: _obscure,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          suffix: IconButton(
                            tooltip: _obscure ? 'Show password' : 'Hide password',
                            icon: Icon(_obscure ? AppIcons.eye : AppIcons.eyeSlash, size: 20, color: p.muted),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ]),
                    ),
                    if (_error != null) ...[const SizedBox(height: 16), ErrorText(_error!)],
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy ? const ButtonSpinner() : const Text('Sign in'),
                    ),
                    const Spacer(),
                    const SizedBox(height: 28),
                    Text(
                      'Forgot your password or need an account?',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: p.muted),
                    ),
                    TextButton(onPressed: _contact, child: const Text('Contact your integrator')),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
