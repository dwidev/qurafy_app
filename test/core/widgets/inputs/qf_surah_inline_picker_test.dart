import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/data/quran_data.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_surah_inline_picker.dart';

void main() {
  testWidgets('baris ringkas menampilkan surah terpilih & tombol buka', (
    tester,
  ) async {
    await _pumpPicker(tester, selected: quranSurahs[0]);

    expect(find.text('Al-Fatihah'), findsOneWidget);
    expect(find.text('Mulai ayat 1 · 7 ayat'), findsOneWidget);
    expect(find.text('Pilih surah'), findsOneWidget);
    // Tertutup → tidak ada kolom cari.
    expect(find.text('Cari surah (nama atau nomor)'), findsNothing);
  });

  testWidgets('subtitle kustom dipakai bila diberikan', (tester) async {
    await _pumpPicker(
      tester,
      selected: quranSurahs[1],
      subtitle: 'Sapi Betina • 286 ayat',
    );

    expect(find.text('Sapi Betina • 286 ayat'), findsOneWidget);
  });

  testWidgets('buka picker → cari → pilih surah memanggil onSelected', (
    tester,
  ) async {
    SurahModel? picked;
    await _pumpPicker(
      tester,
      selected: quranSurahs[0],
      onSelected: (surah) => picked = surah,
    );

    await tester.tap(find.text('Pilih surah'));
    await tester.pumpAndSettle();

    // Terbuka → kolom cari muncul dan tombol berubah jadi "Tutup".
    expect(find.text('Cari surah (nama atau nomor)'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);

    // Pencarian longgar: "baqarah" cocok dengan "Al-Baqarah".
    await tester.enterText(find.byType(TextField), 'baqarah');
    await tester.pumpAndSettle();

    // Hanya Al-Baqarah yang tersisa di daftar hasil (baris ringkas di atas
    // tetap menampilkan surah terpilih saat ini, jadi dicek lewat daftar).
    expect(find.text('Al-Baqarah'), findsOneWidget);
    expect(find.text('Pembukaan • 7 ayat'), findsNothing);

    await tester.tap(find.text('Al-Baqarah'));
    await tester.pumpAndSettle();

    expect(picked?.number, 2);
    // Setelah memilih, picker menutup sendiri.
    expect(find.text('Tutup'), findsNothing);
  });

  testWidgets('pencarian tanpa hasil menampilkan pesan kosong', (tester) async {
    await _pumpPicker(tester, selected: quranSurahs[0]);

    await tester.tap(find.text('Pilih surah'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();

    expect(find.text('Surah tidak ditemukan.'), findsOneWidget);
  });
}

Future<void> _pumpPicker(
  WidgetTester tester, {
  required SurahModel selected,
  ValueChanged<SurahModel>? onSelected,
  String? subtitle,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,

      theme: QurafyTheme.light,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: QfSurahInlinePicker(
            selected: selected,
            onSelected: onSelected ?? (_) {},
            subtitle: subtitle,
          ),
        ),
      ),
    ),
  );
}
