import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/health_provider.dart';
import 'providers/profile_provider.dart';
import 'screens/main_shell.dart';
import 'utils/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => ProfileProvider(),
        ),
        ChangeNotifierProvider<HealthProvider>(
          create: (_) => HealthProvider(),
        ),
      ],
      child: const HealthSyncApp(),
    ),
  );
}

class HealthSyncApp extends StatefulWidget {
  const HealthSyncApp({super.key});

  @override
  State<HealthSyncApp> createState() => _HealthSyncAppState();
}

class _HealthSyncAppState extends State<HealthSyncApp> {
  late final ThemeData _lightTheme;
  late final ThemeData _darkTheme;

  @override
  void initState() {
    super.initState();

    _lightTheme = buildTheme(Brightness.light);
    _darkTheme = buildTheme(Brightness.dark);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<HealthProvider>().start();
      _loadProfile();
    });
  }

  Future<void> _loadProfile() async {
    try {
      await context.read<ProfileProvider>().load();
    } catch (error) {
      debugPrint('Profile loading failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = context.select<ProfileProvider, bool>(
          (provider) => provider.darkMode,
    );

    return MaterialApp(
      title: 'HealthSync AI',
      debugShowCheckedModeBanner: false,
      theme: _lightTheme,
      darkTheme: _darkTheme,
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