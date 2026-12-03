import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/home/presentation/widgets/quick_reading_card.dart';

/// Kartu **TODAY** (QuickReadingCard) punya lima keadaan aksi. Tes ini mengunci
/// teks & tombolnya agar redesign yang hanya mengubah tata letak tidak diam-diam
/// menghilangkan aksi atau mengubah kalimatnya.
void main() {
  Future<void> pump(WidgetTester tester, QuickReadingCard card) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Scaffold(body: SingleChildScrollView(child: card)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tanpa animasi berjalan sendiri (tak mengunci frame)', (
    tester,
  ) async {
    // Dulu panah tombol berdenyut tanpa henti. Selain jadi hiasan yang mencuri
    // perhatian (design system §6), itu membuat `pumpAndSettle` tak pernah
    // tenang. Test ini gagal bila ada animasi berulang yang diperkenalkan lagi.
    await pump(tester, const QuickReadingCard(rangeText: 'Al-Baqarah 1 → 10'));
    expect(find.text('Mulai Membaca'), findsOneWidget);
  });

  testWidgets('gagal memuat menampilkan tombol coba lagi, bukan skeleton', (
    tester,
  ) async {
    var retried = false;

    await pump(
      tester,
      QuickReadingCard(
        errorMessage: 'Tidak dapat terhubung ke server.',
        onRetry: () => retried = true,
      ),
    );

    expect(find.text('Gagal memuat data'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Mulai Membaca'), findsNothing);

    await tester.tap(find.text('Coba lagi'));
    expect(retried, isTrue);
  });

  testWidgets('keadaan normal: tag, rentang, meta, dan tombol Mulai', (
    tester,
  ) async {
    await pump(
      tester,
      const QuickReadingCard(
        tagText: 'HARI KE-3 • PENDING',
        rangeText: 'Al-Baqarah 1 → 10',
        arabicText: 'البقرة',
        pageText: '2–5',
        juzText: 'Juz 1',
        timeText: '~15 mnt',
      ),
    );

    expect(find.text('HARI KE-3 • PENDING'), findsOneWidget);
    expect(find.text('Al-Baqarah 1 → 10'), findsOneWidget);
    expect(find.text('البقرة'), findsOneWidget);
    expect(find.text('Hal 2–5'), findsOneWidget);
    expect(find.text('Juz 1'), findsOneWidget);
    expect(find.text('~15 mnt'), findsOneWidget);
    expect(find.text('Mulai Membaca'), findsOneWidget);
  });

  testWidgets('sudah ada sesi: label jadi Lanjutkan + strip sesi', (
    tester,
  ) async {
    await pump(
      tester,
      const QuickReadingCard(
        sessionCount: 2,
        totalSessionMinutes: 35,
        lastReadDescription: 'Hal 4 (Al-Baqarah: 20)',
      ),
    );

    expect(find.text('Lanjutkan Membaca'), findsOneWidget);
    expect(find.textContaining('Sesi aktif: 2 kali'), findsOneWidget);
    expect(find.textContaining('Terakhir: Hal 4'), findsOneWidget);
  });

  testWidgets('terkunci: catatan penyesuaian + tombol Sesuaikan Jadwal', (
    tester,
  ) async {
    await pump(tester, const QuickReadingCard(isLocked: true));

    expect(
      find.textContaining('Ada jadwal tilawah yang terlewat'),
      findsOneWidget,
    );
    expect(find.text('Sesuaikan Jadwal'), findsOneWidget);
    expect(find.text('Mulai Membaca'), findsNothing);
  });

  testWidgets('dijeda: catatan jeda + tombol Lihat Jeda', (tester) async {
    await pump(tester, const QuickReadingCard(isPaused: true));

    expect(find.textContaining('Perjalananmu dijeda'), findsOneWidget);
    expect(find.text('Lihat Jeda'), findsOneWidget);
    expect(find.text('Mulai Membaca'), findsNothing);
  });

  testWidgets('selesai: strip tenang, tanpa tombol', (tester) async {
    await pump(tester, const QuickReadingCard(isCompleted: true));

    expect(find.text('Jadwal Hari Ini Selesai'), findsOneWidget);
    expect(find.text('Mulai Membaca'), findsNothing);
  });

  testWidgets('hari esok: strip tenang, tanpa tombol baca', (tester) async {
    await pump(tester, const QuickReadingCard(isUpcoming: true));

    expect(find.text('Jadwal Bacaan Hari Esok'), findsOneWidget);
    expect(find.text('Mulai Membaca'), findsNothing);
  });

  testWidgets('menampilkan progres dan metrik rencana terpadu bila ada data', (
    tester,
  ) async {
    await pump(
      tester,
      const QuickReadingCard(
        planTitle: 'Khatam Ramadhan',
        percent: 40,
        streak: '5 Hari',
        sisaHari: '18 Hari',
        targetKhatam: '4 Nov',
        rangeText: 'Al-Baqarah 1 → 10',
      ),
    );

    expect(find.text('Khatam Ramadhan'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('5 Hari'), findsOneWidget);
    expect(find.text('18 Hari'), findsOneWidget);
    expect(find.text('4 Nov'), findsOneWidget);
    expect(find.text('Al-Baqarah 1 → 10'), findsOneWidget);
  });

  testWidgets('tidak meluber di lebar 320px', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pump(
      tester,
      const QuickReadingCard(
        tagText: 'HARI KE-12 • PENDING',
        rangeText: 'Al-Baqarah 1 → 10',
        arabicText: 'البقرة',
        pageText: '2–5',
        juzText: 'Juz 1',
        timeText: '~15 mnt',
        sessionCount: 1,
        totalSessionMinutes: 12,
        lastReadDescription: 'Hal 4 (Al-Baqarah: 20)',
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
