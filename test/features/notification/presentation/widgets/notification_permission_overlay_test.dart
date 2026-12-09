import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/notification/presentation/widgets/notification_permission_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _app({required Widget child}) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('overlay memakai blur tanpa card dan bisa dilewati', (
    tester,
  ) async {
    var later = 0;
    await tester.pumpWidget(
      _app(
        child: NotificationPermissionOverlay(
          permanentlyDenied: false,
          onAllow: () async {},
          onLater: () => later++,
        ),
      ),
    );

    expect(find.text('Notifikasi belum diizinkan'), findsOneWidget);
    expect(find.text('Izinkan'), findsOneWidget);
    expect(find.byType(Card), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('notification_permission_later')),
    );
    await tester.pumpAndSettle();
    expect(later, 1);
  });

  testWidgets('show memanggil onAllow setelah tombol Izinkan ditekan', (
    tester,
  ) async {
    var allowed = 0;
    await tester.pumpWidget(
      _app(
        child: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => NotificationPermissionOverlay.show(
                context,
                permanentlyDenied: false,
                onAllow: () async => allowed++,
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('notification_permission_allow')),
    );
    await tester.pumpAndSettle();
    expect(allowed, 1);
  });

  testWidgets('permanently denied memakai aksi Buka Pengaturan', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        child: NotificationPermissionOverlay(
          permanentlyDenied: true,
          onAllow: () async {},
          onLater: () {},
        ),
      ),
    );

    expect(find.text('Buka Pengaturan'), findsOneWidget);
    expect(find.textContaining('mengaktifkan push notifikasi'), findsOneWidget);
  });
}
