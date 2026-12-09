import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

void main() {
  testWidgets('overlay memakai blur, tanpa card, dan konten tampil', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => QfBlurOverlay.show<void>(
                  context,
                  semanticsLabel: 'Izin',
                  child: const Center(child: Text('KONTEN_OVERLAY')),
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('KONTEN_OVERLAY'), findsOneWidget);
    expect(find.byType(Card), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
