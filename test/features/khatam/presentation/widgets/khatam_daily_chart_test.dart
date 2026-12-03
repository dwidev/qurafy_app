import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive_day.dart';
import 'package:qurafy_app/features/khatam/domain/entities/schedule_reflection.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_daily_chart.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

void main() {
  // `_SelectedDayDetail` memformat tanggal dengan locale `id_ID`.
  setUpAll(() => initializeDateFormatting('id_ID'));

  Position position(int page, {int surah = 1, int verse = 1, int juz = 1}) =>
      Position(
        page: page,
        surah: surah,
        verse: verse,
        juz: juz,
        surahNameId: 'Al-Fatihah',
        surahNameArabic: 'الفاتحة',
      );

  group('KhatamDailyPoint.fromDay — pembulatan menit', () {
    KhatamArchiveDay dayWithSeconds(int seconds) => KhatamArchiveDay(
      scheduleId: 'sch-1',
      dayNumber: 1,
      scheduledDate: DateTime(2026, 9, 6),
      startPosition: position(1),
      endPosition: position(2),
      status: 'completed',
      sessions: [
        KhatamArchiveSession(
          sessionId: 's1',
          sessionNumber: 1,
          startPosition: position(1),
          endPosition: position(2),
          startedAt: DateTime(2026, 9, 6, 5),
          endedAt: DateTime(2026, 9, 6, 5, 1),
          duration: ReadingDuration(
            seconds: seconds,
            minutes: (seconds / 60).round(),
            hours: 0.0,
          ),
        ),
      ],
    );

    test('memakai menit dari server, bukan konversi detik di klien', () {
      // Sesi 10 detik: server bilang 0 menit. Kalau klien mengonversi sendiri
      // dengan `.ceil()` hasilnya 1 menit — berbeda dari rekap dan analitik.
      expect(KhatamDailyPoint.fromDay(dayWithSeconds(10)).minutesRead, 0);
      expect(KhatamDailyPoint.fromDay(dayWithSeconds(29)).minutesRead, 0);
    });

    test('menjumlah `minutes` server, bukan membulatkan total detik', () {
      // Dua sesi 90 detik: masing-masing 2 menit menurut server (round 1,5→2).
      // Menjumlah detik dulu (180s) lalu round juga 3 — tapi yang diuji di
      // sini adalah bahwa sumbernya `minutes` per sesi dari server.
      final day = KhatamArchiveDay(
        scheduleId: 'sch-1',
        dayNumber: 1,
        scheduledDate: DateTime(2026, 9, 6),
        startPosition: position(1),
        endPosition: position(2),
        status: 'completed',
        sessions: [
          for (var i = 0; i < 2; i++)
            KhatamArchiveSession(
              sessionId: 's$i',
              sessionNumber: i + 1,
              startPosition: position(1),
              endPosition: position(2),
              startedAt: DateTime(2026, 9, 6, 5, i * 10),
              endedAt: DateTime(2026, 9, 6, 5, i * 10 + 5),
              duration: const ReadingDuration(
                seconds: 90,
                minutes: 2,
                hours: 0.0,
              ),
            ),
        ],
      );

      expect(KhatamDailyPoint.fromDay(day).minutesRead, 4);
    });

    test('tetap membulatkan ke bawah dan ke atas pada batas 30 detik', () {
      expect(KhatamDailyPoint.fromDay(dayWithSeconds(30)).minutesRead, 1);
      expect(KhatamDailyPoint.fromDay(dayWithSeconds(90)).minutesRead, 2);
    });

    test('61 detik jadi 1 menit, sama dengan server', () {
      expect(KhatamDailyPoint.fromDay(dayWithSeconds(61)).minutesRead, 1);
    });
  });

  KhatamArchiveSession session(
    int number,
    DateTime startedAt,
    int minutes, {
    String? prayerWindow,
  }) => KhatamArchiveSession(
    sessionId: 's$number',
    sessionNumber: number,
    startPosition: position(number * 2),
    endPosition: position(number * 2 + 2),
    startedAt: startedAt,
    endedAt: startedAt.add(Duration(minutes: minutes)),
    duration: ReadingDuration(
      seconds: minutes * 60,
      minutes: minutes,
      hours: (minutes / 60 * 10).round() / 10,
    ),
    prayerWindow: prayerWindow,
  );

  KhatamArchiveDay day(int number, {int sessions = 1}) {
    final date = DateTime(2026, 9, 16 + number);
    return KhatamArchiveDay(
      scheduleId: 'schedule-$number',
      dayNumber: number,
      scheduledDate: date,
      startPosition: position(number * 4),
      endPosition: position(number * 4 + 4),
      status: 'completed',
      sessions: [
        for (var i = 0; i < sessions; i++)
          session(i + 1, DateTime(2026, 9, 16 + number, 20 + i), 12),
      ],
    );
  }

  /// Token warna dari [BuildContext] di dalam widget yang sedang diuji.
  QurafyColors contextColors(WidgetTester tester) {
    final context = tester.element(find.byType(KhatamDailyChart));
    return context.colors;
  }

  /// Finder untuk slot batang ke-[index] (0-based) di dalam grafik.
  ///
  /// Slot batang adalah `GestureDetector` yang tingginya setara area batang
  /// (100px), berbeda dari `GestureDetector` milik ScrollConfiguration yang
  /// setinggi seluruh kartu.
  Finder barSlot(WidgetTester tester, int index) {
    final candidates = find
        .descendant(
          of: find.byType(KhatamDailyChart),
          matching: find.byType(GestureDetector),
        )
        .evaluate()
        .where((element) {
          final box = element.renderObject;
          return box is RenderBox && box.size.height < 150.0;
        })
        .toList();
    return find.byElementPredicate((e) => e == candidates[index]);
  }

  Widget wrap(Widget child) => MaterialApp(
    locale: const Locale('id'),

    supportedLocales: AppLocalizations.supportedLocales,

    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(
      body: ListView(padding: const EdgeInsets.all(16.0), children: [child]),
    ),
  );

  testWidgets('tadabbur hari tampil sebagai mood, bukan ciphertext', (
    tester,
  ) async {
    final withReflection = KhatamArchiveDay(
      scheduleId: 'schedule-1',
      dayNumber: 1,
      scheduledDate: DateTime(2026, 9, 17),
      startPosition: position(1),
      endPosition: position(20),
      status: 'completed',
      sessions: [session(1, DateTime(2026, 9, 17, 20), 12)],
      reflection: ScheduleReflection(
        id: 'r1',
        scheduleId: 'schedule-1',
        feelingEmoji: '😊',
        feelingLabel: 'Tenang',
        encryptedContent: 'base64-ciphertext...',
        encryptionIv: 'base64-iv...',
        createdAt: DateTime(2026, 9, 17, 20, 45),
      ),
    );

    await tester.pumpWidget(wrap(KhatamDailyChart(days: [withReflection])));
    await tester.pumpAndSettle();

    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // Mood plaintext tampil, di dalam baris sesi terakhir hari itu.
    expect(find.text('Tadabbur'), findsOneWidget);
    expect(find.text('Tenang'), findsOneWidget);
    expect(find.text('😊'), findsOneWidget);
    // ...tetapi badan refleksi yang terenkripsi tidak pernah dirender.
    expect(find.textContaining('base64'), findsNothing);
  });

  testWidgets('window sholat tiap sesi tampil sebagai label', (tester) async {
    final withWindow = KhatamArchiveDay(
      scheduleId: 'schedule-1',
      dayNumber: 1,
      scheduledDate: DateTime(2026, 9, 17),
      startPosition: position(1),
      endPosition: position(20),
      status: 'completed',
      sessions: [
        session(1, DateTime(2026, 9, 17, 5), 12, prayerWindow: 'subuh'),
        session(2, DateTime(2026, 9, 17, 20), 8, prayerWindow: 'isya'),
      ],
    );

    await tester.pumpWidget(wrap(KhatamDailyChart(days: [withWindow])));
    await tester.pumpAndSettle();

    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Subuh'), findsOneWidget);
    expect(find.text('Isya'), findsOneWidget);
  });

  testWidgets('hari tanpa refleksi tidak menampilkan blok tadabbur', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(KhatamDailyChart(days: [day(1)])));
    await tester.pumpAndSettle();

    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();

    expect(find.text('Tadabbur'), findsNothing);
  });

  /// Khatam panjang dengan angka besar: tinggi chart harus dihitung dari isi
  /// `ReadingBarChart` yang sebenarnya, bukan tebakan. Sebelum diperbaiki,
  /// kartu ini meluber 2px di bagian bawah pada layar sempit.
  testWidgets('renders tanpa overflow pada layar sempit dan angka besar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      wrap(
        KhatamDailyChart(
          days: [
            for (var i = 1; i <= 30; i++) day(i, sessions: i <= 3 ? 2 : 1),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('grafik tetap dibungkus satu kartu', (tester) async {
    await tester.pumpWidget(wrap(KhatamDailyChart(days: [day(1)])));
    await tester.pumpAndSettle();

    // Grafik memang tampil sebagai kartu, tetapi hanya SATU: tidak ada kartu
    // bersarang di dalamnya (mis. sesi yang dibungkus kartu sendiri).
    final cardFrames = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(KhatamDailyChart),
            matching: find.byType(Container),
          ),
        )
        // Kartu dikenali dari bayangannya; `Divider` dan batang grafik juga
        // memakai border/decoration, jadi keduanya tidak ikut dihitung.
        .where((c) {
          final decoration = c.decoration;
          return decoration is BoxDecoration &&
              decoration.boxShadow != null &&
              decoration.border != null;
        })
        .toList();

    expect(cardFrames, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tetap aman saat target menit diisi (baris target muncul)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      wrap(
        KhatamDailyChart(
          days: [for (var i = 1; i <= 30; i++) day(i)],
          targetMinutes: 20,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('mengetuk batang di ujung menggeser grafik lalu menampilkan '
      'detail lengkap', (tester) async {
    tester.view.physicalSize = const Size(375 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // Hari pertama sengaja dua sesi: rentang hari dan rentang sesi
    // sama-sama tampil, sehingga kedua bentuk itu bisa diperiksa.
    final days = [day(1, sessions: 2), for (var i = 2; i <= 30; i++) day(i)];

    await tester.pumpWidget(wrap(KhatamDailyChart(days: days)));
    await tester.pumpAndSettle();

    // Belum ada rincian sebelum diketuk.
    expect(find.text('HARI'), findsNothing);

    // Tap bar slot #1 (slot hari pertama).
    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // Rincian hari terbuka: badge hari, ringkasan menit/sesi, strip rentang
    // halaman (Dari → Sampai), dan baris perjalanan sesi (Hal. … · Surah: ayat).
    expect(find.text('HARI'), findsOneWidget);
    expect(find.textContaining('menit ·'), findsWidgets);
    expect(find.text('Dari'), findsOneWidget);
    expect(find.text('Sampai'), findsOneWidget);
    expect(find.textContaining('Hal.'), findsWidgets);
    expect(find.textContaining('Al-Fatihah'), findsWidgets);
  });

  testWidgets('mengetuk batang paling kanan menggeser grafik ke tengah', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      wrap(KhatamDailyChart(days: [for (var i = 1; i <= 14; i++) day(i)])),
    );
    await tester.pumpAndSettle();

    // Posisi geser awal.
    final scrollable = find.descendant(
      of: find.byType(KhatamDailyChart),
      matching: find.byType(Scrollable),
    );
    final before = tester
        .state<ScrollableState>(scrollable.first)
        .position
        .pixels;

    // Batang terakhir yang masih terlihat di tepi kanan.
    final slots = find
        .descendant(
          of: find.byType(KhatamDailyChart),
          matching: find.byType(GestureDetector),
        )
        .evaluate()
        .where((e) {
          final box = e.renderObject;
          return box is RenderBox && box.size.height < 150.0;
        })
        .toList();
    expect(slots.length, greaterThanOrEqualTo(7));

    await tester.tap(find.byElementPredicate((e) => e == slots[6]));
    await tester.pumpAndSettle();

    final after = tester
        .state<ScrollableState>(scrollable.first)
        .position
        .pixels;

    expect(tester.takeException(), isNull);
    // Grafik benar-benar bergeser (bukan diam di tempat).
    expect(after, greaterThan(before));
  });

  testWidgets('menggeser grafik setelah memilih batang tidak memunculkan '
      'batang aktif palsu', (tester) async {
    tester.view.physicalSize = const Size(375 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // 30 hari → dua halaman grafik, jadi ada bahan untuk digeser.
    final days = [for (var i = 1; i <= 30; i++) day(i)];

    await tester.pumpWidget(wrap(KhatamDailyChart(days: days)));
    await tester.pumpAndSettle();

    // Pilih batang hari 1.
    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();
    expect(find.text('HARI'), findsOneWidget);

    // Geser grafik sampai halaman kedua terlihat.
    final scrollable = find.descendant(
      of: find.byType(KhatamDailyChart),
      matching: find.byType(Scrollable),
    );
    final controller = tester.state<ScrollableState>(scrollable.first).position;
    controller.jumpTo(controller.maxScrollExtent);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // Geser balik ke awal: rincian hari 1 masih terbuka dan masih menunjuk
    // hari yang sama — seleksi tidak berpindah atau berlipat akibat halaman
    // grafik didaur ulang.
    controller.jumpTo(0);
    await tester.pumpAndSettle();

    expect(find.text('HARI'), findsOneWidget);
    // Badge menampilkan nomor hari yang benar (hari 1), bukan hari lain.
    expect(
      find.descendant(
        of: find.byType(KhatamDailyChart),
        matching: find.text('1'),
      ),
      findsWidgets,
    );
  });

  testWidgets('seluruh grafik dapat digeser tanpa error animasi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      wrap(KhatamDailyChart(days: [for (var i = 1; i <= 40; i++) day(i)])),
    );
    await tester.pumpAndSettle();

    final scrollable = find.descendant(
      of: find.byType(KhatamDailyChart),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable.first).position;

    // Geser bertahap seperti pengguna, berhenti di tiap langkah.
    for (var step = 1; step <= 4; step++) {
      position.jumpTo(position.maxScrollExtent * step / 4);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('satu sesi: pill Dari → Sampai tetap ada, rentang per sesi '
      'tidak diulang', (tester) async {
    final singleSession = KhatamArchiveDay(
      scheduleId: 'schedule-1',
      dayNumber: 1,
      scheduledDate: DateTime(2026, 9, 17),
      startPosition: position(1),
      endPosition: position(21),
      status: 'completed',
      sessions: [
        session(1, DateTime(2026, 9, 17, 5), 42, prayerWindow: 'subuh'),
      ],
    );

    await tester.pumpWidget(wrap(KhatamDailyChart(days: [singleSession])));
    await tester.pumpAndSettle();

    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // Ringkasan jadwal hari itu tetap tampil...
    expect(find.text('Dari'), findsOneWidget);
    expect(find.text('Sampai'), findsOneWidget);

    // ...tetapi di dalam baris sesi tidak ada baris "Surah:ayat → Surah:ayat"
    // yang mengulang rentang yang sama.
    expect(
      find.textContaining('→'),
      findsNothing,
      reason: 'rentang per sesi tidak perlu saat sesinya cuma satu',
    );

    // Yang tersisa tetap informatif: jam, durasi, dan window sholat.
    expect(find.text('05:00 – 05:42'), findsOneWidget);
    expect(find.text('42 menit'), findsOneWidget);
    expect(find.text('Subuh'), findsOneWidget);
  });

  testWidgets('beberapa sesi: rentang hari dan rentang sesi tetap tampil', (
    tester,
  ) async {
    final multiSession = KhatamArchiveDay(
      scheduleId: 'schedule-1',
      dayNumber: 1,
      scheduledDate: DateTime(2026, 9, 17),
      startPosition: position(1),
      endPosition: position(21),
      status: 'completed',
      sessions: [
        session(1, DateTime(2026, 9, 17, 5), 12, prayerWindow: 'subuh'),
        session(2, DateTime(2026, 9, 17, 20), 8, prayerWindow: 'isya'),
      ],
    );

    await tester.pumpWidget(wrap(KhatamDailyChart(days: [multiSession])));
    await tester.pumpAndSettle();

    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // Rentang hari tampil sebagai ringkasan...
    expect(find.text('Dari'), findsOneWidget);
    expect(find.text('Sampai'), findsOneWidget);
    // ...dan tiap sesi tetap punya baris rentangnya sendiri.
    expect(find.textContaining('→'), findsWidgets);
    expect(find.text('Subuh'), findsOneWidget);
    expect(find.text('Isya'), findsOneWidget);
  });

  testWidgets('badge hari dan window sholat netral, bukan hijau aksen', (
    tester,
  ) async {
    final withWindow = KhatamArchiveDay(
      scheduleId: 'schedule-1',
      dayNumber: 12,
      scheduledDate: DateTime(2026, 9, 17),
      startPosition: position(1),
      endPosition: position(21),
      status: 'completed',
      sessions: [
        session(1, DateTime(2026, 9, 17, 5), 12, prayerWindow: 'subuh'),
      ],
    );

    await tester.pumpWidget(wrap(KhatamDailyChart(days: [withWindow])));
    await tester.pumpAndSettle();

    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();

    final colors = contextColors(tester);

    // Badge hari: label "HARI" dan nomornya tidak memakai aksen hijau.
    final hari = tester.widget<Text>(find.text('HARI'));
    expect(hari.style?.color, isNot(colors.accent));
    expect(hari.style?.color, colors.muted);

    // Nomor hari: ambil yang tepat berada di dalam kotak badge (teks "HARI"
    // dan nomornya bersaudara dalam satu Column).
    final badge = find
        .ancestor(of: find.text('HARI'), matching: find.byType(Column))
        .first;
    final nomor = tester.widget<Text>(
      find.descendant(of: badge, matching: find.text('12')),
    );
    expect(nomor.style?.color, isNot(colors.accent));
    expect(nomor.style?.color, colors.body);

    // Label window sholat juga netral.
    final subuh = tester.widget<Text>(find.text('Subuh'));
    expect(subuh.style?.color, isNot(colors.accent));
    expect(subuh.style?.color, colors.muted);
  });

  testWidgets('rincian sesi tampil sebagai timeline, bukan kartu bersarang', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(KhatamDailyChart(days: [day(1, sessions: 3)])),
    );
    await tester.pumpAndSettle();

    await tester.tap(barSlot(tester, 0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // Tiga sesi → tiga baris perjalanan, masing-masing dengan panah "→"
    // menuju posisi selesai.
    expect(find.textContaining('→'), findsNWidgets(3));

    // Kartu tetap hanya satu meski rincian berisi tiga sesi.
    final cardFrames = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(KhatamDailyChart),
            matching: find.byType(Container),
          ),
        )
        .where((c) {
          final decoration = c.decoration;
          return decoration is BoxDecoration &&
              decoration.boxShadow != null &&
              decoration.border != null;
        });
    expect(cardFrames, hasLength(1));
  });
}
