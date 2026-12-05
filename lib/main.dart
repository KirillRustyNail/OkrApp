import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'theme/obsidian_theme.dart';
import 'theme/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  runApp(const MeterApp());
}

class MeterApp extends StatefulWidget {
  const MeterApp({super.key});

  @override
  State<MeterApp> createState() => _MeterAppState();
}

class _MeterAppState extends State<MeterApp> {
  final ThemeController _themeController = ThemeController();

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: _themeController,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: _themeController,
        builder: (context, mode, _) {
          return MaterialApp(
            title: 'Учёт счётчиков',
            debugShowCheckedModeBanner: false,
            theme: ObsidianTheme.data(ObsidianPalette.light),
            darkTheme: ObsidianTheme.data(ObsidianPalette.dark),
            themeMode: mode,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
