import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_verse_card.dart';
import 'package:qurafy_app/core/widgets/reader/qf_flowing_word.dart';
import 'package:qurafy_app/core/widgets/reader/qf_tajweed_text.dart';
import 'package:qurafy_app/core/widgets/reader/qf_word_tooltip.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('id'),

  supportedLocales: AppLocalizations.supportedLocales,

  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: QurafyTheme.light,
  home: Scaffold(body: child),
);

const _words = [
  WordItem(position: 1, textUthmani: 'بِسْمِ'),
  WordItem(position: 2, textUthmani: 'اللَّهِ'),
];

QfVerseCard _card({
  int? activeWordPosition,
  bool isActive = false,
  String translation = '',
}) {
  return QfVerseCard(
    verseNumber: '1',
    arabicText: 'بِسْمِ اللَّهِ',
    tajweedText:
        '<rule class=ghunnah>بِسۡمِ</rule> '
        '<rule class=madda_normal>ٱللَّهِ</rule>',
    showTajweed: true,
    translation: translation,
    words: _words,
    activeWordPosition: activeWordPosition,
    isActive: isActive,
  );
}

Widget _narrow(Widget child) => _wrap(
  Align(
    alignment: Alignment.topLeft,
    child: SizedBox(width: 280, child: SingleChildScrollView(child: child)),
  ),
);

const _longTranslation =
    'Allah mensyariatkan bagimu tentang pembagian warisan untuk anak-anakmu, '
    'yaitu bagian seorang anak laki-laki sama dengan bagian dua anak perempuan, '
    'dan jika anak itu semuanya perempuan lebih dari dua, maka bagi mereka dua '
    'pertiga dari harta yang ditinggalkan, dan jika anak perempuan itu seorang '
    'saja, maka dia memperoleh separuh harta.';

void main() {
  testWidgets(
    'tanpa audio aktif, warna tajwid tetap tampil pada flowing word',
    (tester) async {
      await tester.pumpWidget(_wrap(_card()));

      final flowing = tester.widgetList<QfFlowingWord>(
        find.byType(QfFlowingWord),
      );
      expect(flowing, isNotEmpty);
      expect(flowing.first.spans, isNotNull);
    },
  );

  testWidgets('saat audio berjalan, flowing word memakai span tajwid', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(_card(activeWordPosition: 2, isActive: true)),
    );

    expect(find.byType(QfTajweedText), findsNothing);
    expect(find.byType(QfFlowingWord), findsNWidgets(_words.length));
  });

  testWidgets('kata yang sudah lewat menjadi accent seperti mode biasa', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(_card(activeWordPosition: 2, isActive: true)),
    );

    final words = tester
        .widgetList<QfFlowingWord>(find.byType(QfFlowingWord))
        .toList();
    final pastText = tester.widget<Text>(
      find.descendant(
        of: find.byWidget(words.first),
        matching: find.byType(Text),
      ),
    );

    expect(words.first.isPast, isTrue);
    expect(words.first.text, 'بِسۡمِ');
    expect(pastText.style!.color, QurafyColors.light.accent);
  });

  testWidgets('kata yang belum dibaca tetap memakai warna tajwid', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(_card(activeWordPosition: 1, isActive: true)),
    );

    final words = tester
        .widgetList<QfFlowingWord>(find.byType(QfFlowingWord))
        .toList();
    final unreadSpan = words.last.spans!.first as TextSpan;

    expect(words.last.isPast, isFalse);
    expect(unreadSpan.style!.color, TajweedColors.light.green);
  });

  testWidgets('terjemahan panjang diringkas tiga baris lalu bisa dibuka', (
    tester,
  ) async {
    await tester.pumpWidget(_narrow(_card(translation: _longTranslation)));

    final collapsed = tester.widget<Text>(find.text(_longTranslation));
    expect(collapsed.maxLines, 3);
    expect(find.text('Selengkapnya'), findsOneWidget);

    await tester.tap(find.text('Selengkapnya'));
    await tester.pumpAndSettle();

    final expanded = tester.widget<Text>(find.text(_longTranslation));
    expect(expanded.maxLines, isNull);
    expect(find.text('Sembunyikan'), findsOneWidget);
  });

  testWidgets('terjemahan yang terbuka tidak mengecil saat audio mulai', (
    tester,
  ) async {
    await tester.pumpWidget(_narrow(_card(translation: _longTranslation)));
    await tester.tap(find.text('Selengkapnya'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _narrow(
        _card(
          translation: _longTranslation,
          activeWordPosition: 1,
          isActive: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final expanded = tester.widget<Text>(find.text(_longTranslation));
    expect(expanded.maxLines, isNull);
    expect(find.text('Sembunyikan'), findsOneWidget);
  });

  testWidgets('terjemahan pendek tidak menampilkan tombol', (tester) async {
    await tester.pumpWidget(
      _narrow(_card(translation: 'Segala puji bagi Allah.')),
    );

    expect(find.text('Selengkapnya'), findsNothing);
  });

  testWidgets('mengetuk kata dalam ayat memunculkan tooltip detail kata', (
    tester,
  ) async {
    const wordsWithTranslation = [
      WordItem(position: 1, textUthmani: 'بِسْمِ', translation: 'Dengan nama'),
      WordItem(position: 2, textUthmani: 'اللَّهِ', translation: 'Allah'),
    ];

    int? playedWordPos;

    await tester.pumpWidget(
      _wrap(
        QfVerseCard(
          verseNumber: '1',
          arabicText: 'بِسْمِ اللَّهِ',
          translation: 'Dengan nama Allah',
          words: wordsWithTranslation,
          showTajweed: false,
          onPlayWordPressed: (pos) => playedWordPos = pos,
        ),
      ),
    );

    await tester.tap(find.byType(QfFlowingWord).first);
    await tester.pumpAndSettle();

    expect(find.byType(QfWordTooltip), findsOneWidget);
    expect(find.text('Dengan nama'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    expect(playedWordPos, 1);
  });
}
