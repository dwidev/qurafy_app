import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/router/app_router.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Qurafy Design System',
      theme: QurafyTheme.light,
      darkTheme: QurafyTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: AppRouter.router,
    );
  }
}
