import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/design_system/showcase_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _setThemeMode(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Qurafy Design System',
      theme: QurafyTheme.light,
      darkTheme: QurafyTheme.dark,
      themeMode: _themeMode,
      home: ShowcaseScreen(
        onSetThemeMode: _setThemeMode,
        themeMode: _themeMode,
      ),
    );
  }
}
