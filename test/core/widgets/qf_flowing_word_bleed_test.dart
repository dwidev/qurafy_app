import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/widgets/reader/qf_flowing_word.dart';

void main() {
  final colors = QurafyColors.light;
  const style = TextStyle(fontSize: 21.0, height: 1.0);

  Widget word({required double bleed}) {
    return MaterialApp(
      home: Center(
        child: QfFlowingWord(
          text: 'كلمة',
          isCurrent: true,
          isPast: false,
          duration: const Duration(milliseconds: 100),
          baseStyle: style,
          colors: colors,
          trailingSpace: false,
          maskBleed: bleed,
        ),
      ),
    );
  }

  testWidgets('area cat tambahan tidak mengubah ukuran layout', (tester) async {
    await tester.pumpWidget(word(bleed: 0));
    final plainSize = tester.getSize(find.byType(QfFlowingWord));

    await tester.pumpWidget(word(bleed: 18.0));
    await tester.pump();

    expect(tester.getSize(find.byType(QfFlowingWord)), plainSize);
    expect(find.byType(ShaderMask), findsOneWidget);
  });
}
