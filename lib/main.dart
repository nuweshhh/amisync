import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_shell.dart';
import 'services/notification_service.dart';
import 'services/settings_service.dart';
import 'theme/liquid_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await ThemeController.load();
  await AppSettings.load();
  await NotificationService.init();
  runApp(const AmizoneApp());
}

class AmizoneApp extends StatelessWidget {
  const AmizoneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'AmiSync',
          debugShowCheckedModeBanner: false,
          themeMode: themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            useMaterial3: true,
            scaffoldBackgroundColor: GlassPalette.light.scaffoldBg,
            colorScheme: ColorScheme.fromSeed(
              seedColor: GlassPalette.light.accent,
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            useMaterial3: true,
            scaffoldBackgroundColor: GlassPalette.dark.scaffoldBg,
            colorScheme: ColorScheme.fromSeed(
              seedColor: GlassPalette.dark.accent,
              brightness: Brightness.dark,
            ),
          ),
          home: const HomeShell(),
        );
      },
    );
  }
}