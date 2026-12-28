import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/health_provider.dart';
import 'providers/profile_provider.dart';
import 'screens/main_shell.dart';
import 'utils/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final profile = ProfileProvider();
  await profile.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => profile,
          lazy: false,
        ),
        ChangeNotifierProvider<HealthProvider>(
          create: (_) => HealthProvider()..start(),
          lazy: false,
        ),
      ],
      child: const HealthSyncApp(),
    ),
  );
}

class HealthSyncApp extends StatelessWidget {
  const HealthSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    final darkMode = context.select<ProfileProvider, bool>(
          (provider) => provider.darkMode,
    );

    return MaterialApp(
      title: 'HealthSync AI',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: const Duration(milliseconds: 300),
      themeAnimationCurve: Curves.easeInOutCubic,
      home: const MainShell(),
      builder: (context, child) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}