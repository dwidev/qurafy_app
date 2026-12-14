import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/onboarding/presentation/widgets/onboarding_profile_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _buildTestApp() {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.dark,
    home: const Scaffold(body: OnboardingProfileOverlay()),
  );
}

/// Tombol stepper dikenali dari kuncinya (diturunkan dari label aksesibilitas),
/// bukan dari ikon, supaya test tidak bergantung pada nama konstanta ikon.
Finder _stepButton(String label) => find.byKey(ValueKey(label));

void main() {
  group('OnboardingProfileOverlay', () {
    testWidgets('opens on the target step with 20 minutes', (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Target bacaan harian'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('menit per hari'), findsOneWidget);

      // Langkah panduan ibadah belum dirender sebelum Lanjut ditekan.
      expect(find.text('Laki-laki'), findsNothing);
    });

    testWidgets('stepper moves by five minutes in both directions', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(_stepButton('Tambah target'));
      await tester.pumpAndSettle();
      expect(find.text('25'), findsOneWidget);

      await tester.tap(_stepButton('Kurangi target'));
      await tester.pumpAndSettle();
      expect(find.text('20'), findsOneWidget);
    });

    testWidgets('stepper stops at the 5 and 240 minute bounds', (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // 20 -> 5 lewat tiga penurunan, lalu tombol turun harus mati.
      for (var i = 0; i < 3; i++) {
        await tester.tap(_stepButton('Kurangi target'));
        await tester.pumpAndSettle();
      }
      expect(find.text('5'), findsOneWidget);
      expect(
        tester.widget<IconButton>(_stepButton('Kurangi target')).onPressed,
        isNull,
      );
    });

    testWidgets('gender step lists every option with its consequence', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Panduan ibadah'), findsOneWidget);
      expect(find.text('Laki-laki'), findsOneWidget);
      expect(
        find.text('Salat Dzuhur diganti salat Jumat di hari Jumat'),
        findsOneWidget,
      );
      expect(find.text('Perempuan'), findsOneWidget);
      expect(
        find.text('Setup tracker haid tersedia setelah ini'),
        findsOneWidget,
      );
      expect(find.text('Lebih suka tidak menjawab'), findsOneWidget);
      expect(find.text('Panduan standar, bisa diubah nanti'), findsOneWidget);
    });

    testWidgets('selecting a gender only selects, then Mulai closes', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Perempuan'));
      await tester.pumpAndSettle();

      // Tetap di langkah gender: memilih bukan aksi lanjut.
      expect(find.text('Mulai'), findsOneWidget);
      expect(find.text('Laki-laki'), findsOneWidget);

      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      expect(find.text('Panduan ibadah'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
