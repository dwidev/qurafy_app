import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/home/presentation/widgets/dashboard_shortcut_menu.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

void main() {
  Future<List<String>> pumpMenu(WidgetTester tester) async {
    final taps = <String>[];
    tester.view.physicalSize = const Size(320.0, 640.0);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: DashboardShortcutMenu(onTap: taps.add),
          ),
        ),
      ),
    );
    return taps;
  }

  List<String> avatarAssets(WidgetTester tester) => tester
      .widgetList<Image>(find.byType(Image))
      .map((image) => (image.image as AssetImage).assetName)
      .toList();

  double fadeOf(WidgetTester tester, int id) => tester
      .widget<Opacity>(find.byKey(ValueKey<String>('reciter-fade-$id')))
      .opacity;

  testWidgets('pintasan muat di layar sempit tanpa luber', (tester) async {
    await pumpMenu(tester);

    expect(tester.takeException(), isNull);
    for (final label in const ['Murottal', 'Tersimpan', 'Zikir']) {
      expect(find.text(label), findsOneWidget);
    }
    // Mode Hafalan disembunyikan sampai datanya nyata (roadmap 0.3).
    expect(find.text('Hafalan'), findsNothing);
  });

  testWidgets('menekan pintasan mengirim rutenya', (tester) async {
    final taps = await pumpMenu(tester);

    await tester.tap(find.text('Tersimpan'));
    await tester.pump();

    expect(taps, [AppRouter.bookmarksPath]);
  });

  testWidgets('avatar qari keluar, masuk, lalu berganti qari', (tester) async {
    await pumpMenu(tester);
    expect(avatarAssets(tester), [
      'assets/images/reciters/97.jpg',
      'assets/images/reciters/13.jpg',
      'assets/images/reciters/159.jpg',
    ]);
    expect(fadeOf(tester, 159), 1.0);

    await tester.pump(const Duration(milliseconds: 1300));
    expect(fadeOf(tester, 159), 0.0);
    expect(fadeOf(tester, 13), 0.0);
    expect(fadeOf(tester, 97), inExclusiveRange(0.0, 1.0));

    await tester.pump(const Duration(milliseconds: 2200));
    expect(avatarAssets(tester), [
      'assets/images/reciters/3.jpg',
      'assets/images/reciters/2.jpg',
      'assets/images/reciters/1.jpg',
    ]);
    expect(fadeOf(tester, 1), 1.0);
    expect(fadeOf(tester, 2), 1.0);
    expect(fadeOf(tester, 3), 1.0);
  });
}
