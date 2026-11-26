import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'prefs.dart';
import 'router.dart';
import 'services.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appPrefs.load();
  await pushService.init(backend);
  await authController.load();
  runApp(const HomeNotifierApp());
}

class HomeNotifierApp extends StatelessWidget {
  const HomeNotifierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appPrefs,
      builder: (context, _) => MaterialApp.router(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: appPrefs.themeMode,
        routerConfig: appRouter,
        builder: (context, child) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            ),
            child: child!,
          );
        },
      ),
    );
  }
}
