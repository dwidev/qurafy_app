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

/// Membuka langkah jenis kelamin dari langkah pertama.
Future<void> _openGenderStep(WidgetTester tester) async {
  await tester.pumpWidget(_buildTestApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Lanjut'));
  await tester.pumpAndSettle();
}

void main() {
  group('OnboardingProfileOverlay', () {
    testWidgets('opens on the target step with 20 minutes', (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Target bacaan harian'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('menit per hari'), findsOneWidget);

      // Langkah jenis kelamin belum dirender sebelum Lanjut ditekan.
      expect(find.text('Laki-laki'), findsNothing);
      // Di langkah pertama tidak ada tombol kembali.
      expect(find.text('Kembali'), findsNothing);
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

    testWidgets('stepper stops at the 5 minute bound', (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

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
      await _openGenderStep(tester);

      expect(find.text('Jenis kelamin'), findsOneWidget);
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

    testWidgets('Kembali returns to the target step and keeps its value', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(_stepButton('Tambah target'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();

      expect(find.text('Target bacaan harian'), findsOneWidget);
      // Nilai yang sudah diatur tidak hilang saat mundur.
      expect(find.text('25'), findsOneWidget);
    });

    testWidgets('choosing female adds the cycle step before finishing', (
      tester,
    ) async {
      await _openGenderStep(tester);

      await tester.tap(find.text('Perempuan'));
      await tester.pumpAndSettle();
      // Memilih tidak langsung lanjut: tombol masih Lanjut.
      expect(find.text('Lanjut'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Siklus haid'), findsOneWidget);
      expect(find.text('Lama haid'), findsOneWidget);
      expect(find.text('Panjang siklus'), findsOneWidget);
      expect(find.text('Haid terakhir mulai'), findsOneWidget);
      // Langkah terakhir memakai tombol Mulai.
      expect(find.text('Mulai'), findsOneWidget);
    });

    testWidgets('choosing a non-female option finishes in two steps', (
      tester,
    ) async {
      await _openGenderStep(tester);

      await tester.tap(find.text('Laki-laki'));
      await tester.pumpAndSettle();

      // Tanpa langkah siklus, tombol sudah Mulai dan menutup overlay.
      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      expect(find.text('Jenis kelamin'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('cycle step steppers stay inside their bounds', (tester) async {
      await _openGenderStep(tester);
      await tester.tap(find.text('Perempuan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('6 hari'), findsOneWidget);
      await tester.tap(_stepButton('Tambah lama haid'));
      await tester.pumpAndSettle();
      expect(find.text('7 hari'), findsOneWidget);

      for (var i = 0; i < 4; i++) {
        await tester.tap(_stepButton('Kurangi lama haid'));
        await tester.pumpAndSettle();
      }
      // 7 -> 3, lalu tombol turun mati di batas bawah.
      expect(find.text('3 hari'), findsOneWidget);
      expect(
        tester.widget<IconButton>(_stepButton('Kurangi lama haid')).onPressed,
        isNull,
      );
    });
  });
}
