import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/qf_mushaf_header.dart';
import 'package:qurafy_app/features/quran/presentation/pages/tajweed_info_page.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: child,
  );
}

void main() {
  testWidgets('menampilkan legenda warna tanpa markup mentah', (tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const TajweedInfoPage()));

    expect(find.text('Warna tajwid'), findsOneWidget);
    expect(find.text('وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا'), findsOneWidget);
    expect(find.textContaining('Sistem bisa salah'), findsOneWidget);
    expect(find.text('Ham wasl'), findsOneWidget);
    expect(find.text('Idgham bilaghunnah'), findsOneWidget);
    expect(find.text('Mad wajib muttasil'), findsOneWidget);
    expect(find.textContaining('<rule'), findsNothing);
  });

  testWidgets('ikon info tajwid hanya muncul saat callback diisi', (
    tester,
  ) async {
    Widget header(VoidCallback? onInfo) {
      return _wrap(
        Scaffold(
          body: QfMushafHeader(
            surahName: 'Al-Fatihah',
            surahNameArabic: 'الفاتحة',
            pageNumber: 1,
            juzNumber: 1,
            onBackPressed: () {},
            onTajweedInfoPressed: onInfo,
          ),
        ),
      );
    }

    await tester.pumpWidget(header(null));
    expect(find.byTooltip('Panduan warna tajwid'), findsNothing);

    await tester.pumpWidget(header(() {}));
    expect(find.byTooltip('Panduan warna tajwid'), findsOneWidget);
  });
}
