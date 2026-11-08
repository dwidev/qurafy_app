import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_verse_card.dart';
import 'package:qurafy_app/core/widgets/reader/qf_flowing_word.dart';
import 'package:qurafy_app/core/widgets/reader/qf_tajweed_text.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

Widget _wrap(QfVerseCard card) => MaterialApp(
  theme: QurafyTheme.light,
  home: Scaffold(body: card),
);

const _words = [
  WordItem(position: 1, textUthmani: 'بِسْمِ'),
  WordItem(position: 2, textUthmani: 'اللَّهِ'),
];

QfVerseCard _card({int? activeWordPosition, bool isActive = false}) {
  return QfVerseCard(
    verseNumber: '1',
    arabicText: 'بِسْمِ اللَّهِ',
    tajweedText:
        '<rule class=ghunnah>بِسۡمِ</rule> '
        '<rule class=madda_normal>ٱللَّهِ</rule>',
    showTajweed: true,
    translation: '',
    words: _words,
    activeWordPosition: activeWordPosition,
    isActive: isActive,
  );
}

void main() {
  testWidgets('tanpa audio aktif, warna tajwid tetap tampil', (tester) async {
    await tester.pumpWidget(_wrap(_card()));

    expect(find.byType(QfTajweedText), findsOneWidget);
    expect(find.byType(QfFlowingWord), findsNothing);
  });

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
}
