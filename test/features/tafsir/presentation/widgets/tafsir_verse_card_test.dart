import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/router/params/tafsir_route_params.dart';
import 'package:qurafy_app/features/tafsir/presentation/widgets/tafsir_verse_card.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

const _longVerse =
    'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ '
    'ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ مَـٰلِكِ يَوْمِ ٱلدِّينِ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ '
    'نَسْتَعِينُ ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ '
    'عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ';

const _longTranslation =
    'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang. Segala puji bagi '
    'Allah, Tuhan seluruh alam, Yang Maha Pengasih, Maha Penyayang, Pemilik '
    'hari pembalasan. Hanya kepada Engkaulah kami menyembah dan hanya kepada '
    'Engkaulah kami memohon pertolongan. Tunjukilah kami jalan yang lurus.';

Widget _wrapper(TafsirRouteParams params) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(
      body: SingleChildScrollView(
        child: SizedBox(
          width: 360,
          child: TafsirVerseCard(params: params, question: 'Boleh jelasin?'),
        ),
      ),
    ),
  );
}

TafsirRouteParams _params({String translation = _longTranslation}) {
  return TafsirRouteParams(
    surah: 1,
    ayah: 1,
    surahName: 'Al-Fatihah',
    verseText: _longVerse,
    translation: translation,
  );
}

void main() {
  testWidgets(
    'ayat dan terjemahan panjang dipotong sampai Selengkapnya ditekan',
    (tester) async {
      await tester.pumpWidget(_wrapper(_params()));

      expect(find.text('Selengkapnya'), findsOneWidget);

      Text arabicText() => tester
          .widgetList<Text>(find.byType(Text))
          .firstWhere((text) => text.data == _longVerse);

      expect(arabicText().maxLines, 2);

      await tester.tap(find.text('Selengkapnya'));
      await tester.pumpAndSettle();

      expect(find.text('Ringkas'), findsOneWidget);
      expect(arabicText().maxLines, isNull);
    },
  );

  testWidgets('ayat pendek tidak menampilkan tombol Selengkapnya', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapper(
        TafsirRouteParams(
          surah: 1,
          ayah: 1,
          surahName: 'Al-Fatihah',
          verseText: 'بِسْمِ ٱللَّهِ',
          translation: 'Dengan nama Allah.',
        ),
      ),
    );

    expect(find.text('Selengkapnya'), findsNothing);
  });
}
