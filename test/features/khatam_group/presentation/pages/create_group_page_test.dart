import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/create_group_page.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: QurafyTheme.light, home: const CreateGroupPage()),
    );
    await tester.pumpAndSettle();
  }

  /// Scroll list form sampai field dengan hint [hint] terlihat, lalu kembalikan
  /// findernya. ListView membangun item secara lazy, jadi field di bawah lipatan
  /// perlu di-scroll dulu sebelum bisa ditemukan.
  Future<Finder> fieldByHint(WidgetTester tester, String hint) async {
    final field = find.widgetWithText(TextField, hint);
    await tester.scrollUntilVisible(
      field,
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    return field;
  }

  /// Ketik nama grup, cari & undang [count] pengguna, lalu buka sheet konfirmasi.
  Future<void> inviteAndConfirm(WidgetTester tester, int count) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Mis. Khatam Keluarga'),
      'Khatam Keluarga',
    );
    await tester.pumpAndSettle();

    const users = [
      'Aisyah',
      'Fajar',
      'Nadia',
      'Rizki',
      'Hana',
      'Bagas',
      'Sarah',
    ];
    for (final name in users.take(count)) {
      final search = await fieldByHint(tester, 'Cari nama pengguna');
      await tester.enterText(search, name);
      await tester.pumpAndSettle();

      final addButton = find.byIcon(LucideIcons.plus);
      expect(
        addButton,
        findsWidgets,
        reason: 'hasil pencarian "$name" harus punya tombol tambah',
      );
      await tester.tap(addButton.first);
      await tester.pumpAndSettle();
    }

    final submit = find.widgetWithText(ElevatedButton, 'Buat grup');
    await tester.scrollUntilVisible(
      submit,
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
  }

  testWidgets('pratinjau undangan dibatasi 5 avatar + badge +N', (
    tester,
  ) async {
    await pumpPage(tester);
    await inviteAndConfirm(tester, 7);

    expect(find.text('Buat grup ini?'), findsOneWidget);

    // 7 diundang → 5 tampil, 2 sisanya diringkas jadi badge "+2".
    expect(find.text('+2'), findsOneWidget);
    // Nama hanya menyebut yang tampil, disusul ringkasan sisanya.
    expect(find.textContaining('+2 lainnya'), findsOneWidget);
  });

  testWidgets('rentang bacaan tampil untuk kedua mode, bukan teks bebas', (
    tester,
  ) async {
    await pumpPage(tester);

    // Default mode Estafet — rentang tetap muncul (dulu hanya di Bersama).
    await tester.scrollUntilVisible(
      find.text('Rentang bacaan'),
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Rentang bacaan'), findsOneWidget);
    expect(find.text('Khatam penuh'), findsOneWidget);
    expect(find.text('Dari Juz'), findsOneWidget);
    expect(find.text('Dari Surah'), findsOneWidget);

    // Pindah ke mode Khatam Bersama — rentang tetap tampil.
    await tester.scrollUntilVisible(
      find.text('Khatam Bersama'),
      -200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Khatam Bersama'));
    await tester.pumpAndSettle();
    expect(find.text('Rentang bacaan'), findsOneWidget);
  });

  testWidgets('pilih Dari Juz memunculkan pemilih juz', (tester) async {
    await pumpPage(tester);

    final juzSegment = find.text('Dari Juz');
    await tester.scrollUntilVisible(
      juzSegment,
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(juzSegment);
    await tester.pumpAndSettle();

    // Pemilih juz hadir — chip "1" (juz pertama) muncul setelah segmen dipilih.
    expect(find.text('1'), findsWidgets);
    // Chip juz bisa ditekan tanpa error (baris bisa digulir mendatar).
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    // Tidak ada pemilih ayat di mode juz.
    expect(find.text('Ayat'), findsNothing);
  });

  testWidgets('pilih Dari Surah hanya memilih surah, mulai ayat 1', (
    tester,
  ) async {
    await pumpPage(tester);

    final surahSegment = find.text('Dari Surah');
    await tester.scrollUntilVisible(
      surahSegment,
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(surahSegment);
    await tester.pumpAndSettle();

    // Default surah 1 (Al-Fatihah), selalu mulai ayat 1 — tak ada pemilih ayat.
    expect(find.text('Al-Fatihah'), findsOneWidget);
    expect(find.textContaining('Mulai ayat 1'), findsOneWidget);
    expect(find.text('Ayat'), findsNothing);
  });
}
