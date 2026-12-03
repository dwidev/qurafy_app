import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/qf_mushaf_ayah_sheet.dart';

const _longVerse =
    'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ '
    'ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ مَـٰلِكِ يَوْمِ ٱلدِّينِ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ '
    'نَسْتَعِينُ ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ';

const _longTranslation =
    'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang. Segala puji bagi '
    'Allah, Tuhan seluruh alam, Yang Maha Pengasih, Maha Penyayang, Pemilik '
    'hari pembalasan. Hanya kepada Engkaulah kami menyembah.';

Widget _host() {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => QfMushafAyahSheet.show(
              context,
              surahName: 'Al-Fatihah',
              surahNameArabic: 'الفاتحة',
              ayahNumber: 1,
              juzNumber: 1,
              ayahText: _longVerse,
              translation: _longTranslation,
              showSaveSession: true,
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('lembar tidak overflow di layar pendek dan ayat bisa dibuka', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host());
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Selengkapnya'), findsOneWidget);

    await tester.tap(find.text('Selengkapnya'));
    await tester.pumpAndSettle();

    expect(find.text('Ringkas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ayat pendek tidak menampilkan tombol Selengkapnya', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => QfMushafAyahSheet.show(
                context,
                surahName: 'Al-Fatihah',
                surahNameArabic: 'الفاتحة',
                ayahNumber: 1,
                ayahText: 'بِسْمِ ٱللَّهِ',
                translation: 'Dengan nama Allah.',
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    expect(find.text('Selengkapnya'), findsNothing);
  });
}
