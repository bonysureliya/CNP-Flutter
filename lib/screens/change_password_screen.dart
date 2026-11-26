import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/ui.dart';
import 'change_password_form.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          const Align(alignment: Alignment.centerLeft, child: AppBackButton()),
          const SizedBox(height: 20),
          Text('Change password', style: titleStyle(context)),
          const SizedBox(height: 8),
          Text('Other phones signed in to your account will be signed out.',
              style: TextStyle(fontSize: 15, color: context.palette.muted, height: 1.4)),
          const SizedBox(height: 28),
          ChangePasswordForm(
            onDone: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed.')));
              context.pop();
            },
          ),
        ]),
      ),
    );
  }
}
