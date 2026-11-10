import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/qf_word_tooltip.dart';

Widget _buildWrapper({required Widget child, ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? QurafyTheme.light,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets(
    'QfWordTooltip merender teks Arab, terjemahan, dan merespon tombol segitiga play',
    (tester) async {
      var playPressed = false;

      await tester.pumpWidget(
        _buildWrapper(
          child: QfWordTooltip(
            arabicText: 'ٱلرَّحْمَـٰنِ',
            translation: 'Yang Maha Pengasih',
            isPlaying: false,
            onPlayAudio: () => playPressed = true,
          ),
        ),
      );

      expect(find.text('ٱلرَّحْمَـٰنِ'), findsOneWidget);
      expect(find.text('Yang Maha Pengasih'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      expect(playPressed, isTrue);
    },
  );

  testWidgets('QfWordTooltip menampilkan state aktif saat audio diputar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildWrapper(
        child: const QfWordTooltip(
          arabicText: 'ٱلرَّحِيمِ',
          translation: 'Maha Penyayang',
          isPlaying: true,
        ),
      ),
    );

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
  });

  testWidgets(
    'QfWordTooltip.showAt memunculkan overlay tooltip dan dapat ditutup via tap luar',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: QurafyTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    QfWordTooltip.showAt(
                      context: context,
                      targetRect: const Rect.fromLTWH(100.0, 300.0, 50.0, 30.0),
                      arabicText: 'مَـٰلِكِ',
                      translation: 'Pemilik',
                    );
                  },
                  child: const Text('Buka'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.text('مَـٰلِكِ'), findsOneWidget);
      expect(find.text('Pemilik'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      // Tutup via tap area luar
      await tester.tapAt(const Offset(10.0, 10.0));
      await tester.pumpAndSettle();

      expect(find.text('مَـٰلِكِ'), findsNothing);
    },
  );
}
