import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/home/presentation/widgets/dashboard_shortcut_menu.dart';

void main() {
  Future<void> pumpMenu(
    WidgetTester tester,
    ValueChanged<String> onTap, {
    double textScale = 1.0,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(body: DashboardShortcutMenu(onTap: onTap)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('keempat tujuan tampil dan mengetuknya membawa route-nya', (
    tester,
  ) async {
    final tapped = <String>[];
    await pumpMenu(tester, tapped.add);

    expect(DashboardShortcutMenu.items, hasLength(4));
    for (final item in DashboardShortcutMenu.items) {
      expect(find.text(item.label), findsOneWidget);
    }

    await tester.tap(find.text('Murottal'));
    await tester.tap(find.text('Tersimpan'));
    expect(tapped, [AppRouter.mediaPlayerPath, AppRouter.bookmarksPath]);

    // Doa belum punya halaman: kartunya tampil tapi tidak menavigasi.
    await tester.tap(find.text('Doa'));
    expect(tapped, hasLength(2));
  });

  testWidgets('label tidak meluber pada skala teks besar', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpMenu(tester, (_) {}, textScale: 2.0);

    expect(tester.takeException(), isNull);
  });
}
