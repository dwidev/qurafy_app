import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/notification/presentation/widgets/notification_permission_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _app({required VoidCallback onAllow, required VoidCallback onLater}) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(
      body: NotificationPermissionOverlay(onAllow: onAllow, onLater: onLater),
    ),
  );
}

void main() {
  testWidgets('overlay menjelaskan push vs daftar dan bisa dilewati', (
    tester,
  ) async {
    var allowed = 0;
    var later = 0;

    await tester.pumpWidget(
      _app(onAllow: () => allowed++, onLater: () => later++),
    );

    expect(find.text('Notifikasi belum diizinkan'), findsOneWidget);
    expect(
      find.textContaining('tidak akan muncul sebagai push'),
      findsOneWidget,
    );
    expect(
      find.textContaining('daftar notifikasi di dalam aplikasi'),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('notification_permission_later')),
    );
    await tester.pumpAndSettle();
    expect(later, 1);
    expect(allowed, 0);

    await tester.tap(
      find.byKey(const ValueKey('notification_permission_allow')),
    );
    await tester.pumpAndSettle();
    expect(allowed, 1);
  });
}
