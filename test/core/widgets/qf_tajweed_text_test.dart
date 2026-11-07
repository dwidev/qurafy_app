import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/qf_tajweed_text.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: QurafyTheme.light,
  home: Scaffold(body: child),
);

QfTajweedText _text({
  required String tajweedText,
  String fallback = 'fallback',
  bool enabled = true,
}) {
  return QfTajweedText(
    tajweedText: tajweedText,
    fallbackText: fallback,
    baseStyle: const TextStyle(fontSize: 20.0),
    colors: QurafyColors.light,
    tajweedColors: TajweedColors.light,
    enabled: enabled,
  );
}

void main() {
  testWidgets('enabled=false merender teks fallback', (tester) async {
    await tester.pumpWidget(
      _wrap(_text(tajweedText: '<rule class=ghunnah>ن</rule>', enabled: false)),
    );

    expect(find.text('fallback'), findsOneWidget);
  });

  testWidgets('markup rusak jatuh ke teks fallback', (tester) async {
    await tester.pumpWidget(_wrap(_text(tajweedText: '<rule class=ghunnah>ن')));

    expect(find.text('fallback'), findsOneWidget);
  });

  testWidgets('teks valid dirender dengan warna aturan', (tester) async {
    await tester.pumpWidget(
      _wrap(_text(tajweedText: '<rule class=madda_normal>ٱ</rule>')),
    );

    final text = tester.widget<Text>(find.byType(Text));
    final span = text.textSpan! as TextSpan;
    final child = span.children!.single as TextSpan;

    expect(child.style!.color, TajweedColors.light.green);
  });

  testWidgets('token madd hanya-tanda menyerap huruf dasarnya', (tester) async {
    await tester.pumpWidget(
      _wrap(_text(tajweedText: 'مَ<rule class=madda_normal>ـٰ</rule>')),
    );

    final text = tester.widget<Text>(find.byType(Text));
    final span = text.textSpan! as TextSpan;
    final child = span.children!.single as TextSpan;

    expect(child.text, 'مَـٰ');
    expect(child.style!.color, TajweedColors.light.green);
  });

  testWidgets('harakat setelah token berwarna ikut terwarna', (tester) async {
    await tester.pumpWidget(
      _wrap(_text(tajweedText: '<rule class=ghunnah>نّ</rule>َاسُ')),
    );

    final text = tester.widget<Text>(find.byType(Text));
    final span = text.textSpan! as TextSpan;
    final children = span.children!.cast<TextSpan>();

    // ن + shadda + fatha (harakat fatha di luar tag ikut terserap).
    expect(children.first.text, '\u0646\u0651\u064E');
    expect(children.first.style!.color, TajweedColors.light.pink);
  });

  testWidgets('custom-alef-maksora bersarang tetap mewarnai huruf dasar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _text(
          tajweedText:
              'أَمۡو<rule class=madda_normal>'
              '<rule class=custom-alef-maksora>ٰ</rule>'
              '</rule>لَهُمۡ',
        ),
      ),
    );

    final text = tester.widget<Text>(find.byType(Text));
    final span = text.textSpan! as TextSpan;
    final children = span.children!.cast<TextSpan>();
    final madda = children.firstWhere(
      (c) => c.style!.color == TajweedColors.light.green,
    );

    // و (U+0648) + tanda alef kecil (U+0670) terserap jadi satu token madda.
    expect(madda.text, '\u0648\u0670');
  });
}
