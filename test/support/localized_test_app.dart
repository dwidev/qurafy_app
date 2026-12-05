import 'package:flutter/material.dart';

import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// `MaterialApp` untuk widget test: memakai delegate lokalisasi dan locale
/// yang sama seperti app berjalan, supaya `context.l10n` tidak null.
///
/// Hanya menambahkan lokalisasi; `theme` dibiarkan apa adanya agar test yang
/// tidak memakai tema app tetap berperilaku seperti sebelumnya.
Widget localizedTestApp(
  Widget? home, {
  Locale locale = const Locale('id'),
  ThemeData? theme,
  List<NavigatorObserver> navigatorObservers = const [],
  Map<String, WidgetBuilder> routes = const {},
  RouteFactory? onGenerateRoute,
  RouterConfig<Object>? routerConfig,
}) {
  if (routerConfig != null) {
    return MaterialApp.router(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: theme,
      routerConfig: routerConfig,
    );
  }
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: theme,
    navigatorObservers: navigatorObservers,
    routes: routes,
    onGenerateRoute: onGenerateRoute,
    home: home,
  );
}
