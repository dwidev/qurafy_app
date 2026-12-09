import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/notification/presentation/pages/notification_settings_page.dart';
import 'package:qurafy_app/features/notification/presentation/widgets/notification_permission_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('disclaimer menjelaskan push mati dan bisa membuka pengaturan', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: NotificationSystemDisclaimer(onAllow: () => tapped++),
          ),
        ),
      ),
    );

    expect(find.textContaining('mengaktifkan push notifikasi'), findsOneWidget);
    // Banner: latar surface + border tipis, bukan teks polos.
    final container = tester.widget<Container>(
      find
          .ancestor(
            of: find.textContaining('mengaktifkan push notifikasi'),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = container.decoration! as BoxDecoration;
    // Tint, bukan putih polos; tanpa border/radius.
    expect(decoration.color, isNot(Colors.white));
    expect(decoration.border, isNull);
    expect(decoration.borderRadius, isNull);
    // Full-bleed: selebar layar uji.
    expect(
      tester.getSize(find.byType(NotificationSystemDisclaimer)).width,
      tester.view.physicalSize.width / tester.view.devicePixelRatio,
    );
    // Banner dirender di dalam SingleChildScrollView, jadi ikut ter-scroll.
    expect(
      find.ancestor(
        of: find.byType(NotificationSystemDisclaimer),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Daftar notifikasi tetap tersedia'),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('notif_permission_allow_action')),
    );
    await tester.pumpAndSettle();
    expect(tapped, 1);
  });

  testWidgets('body overlay memakai kalimat yang sama dengan disclaimer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Scaffold(
          body: Column(
            children: [
              NotificationSystemDisclaimer(onAllow: () {}),
              Expanded(
                child: NotificationPermissionOverlay(
                  permanentlyDenied: true,
                  onAllow: () async {},
                  onLater: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      find.textContaining('mengaktifkan push notifikasi'),
      findsNWidgets(2),
    );
  });
}
