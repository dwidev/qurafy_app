import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/plan_timeline_list.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  KhatamSchedule schedule({
    required String id,
    required int dayNumber,
    required int surah,
  }) {
    return KhatamSchedule(
      id: id,
      planId: 'p-1',
      dayNumber: dayNumber,
      scheduledDate: DateTime.now().add(Duration(days: dayNumber - 1)),
      startPosition: Position(
        page: dayNumber,
        surah: surah,
        verse: 1,
        juz: 1,
        surahNameId: 'Surah $surah',
        surahNameArabic: 'سورة$surah',
      ),
      endPosition: Position(
        page: dayNumber + 10,
        surah: surah,
        verse: 20,
        juz: 2,
        surahNameId: 'Surah $surah',
        surahNameArabic: 'سورة$surah',
      ),
      status: 'upcoming',
    );
  }

  Widget buildList(List<KhatamSchedule> schedules, {String? currentId}) {
    return localizedTestApp(
      Scaffold(
        body: SingleChildScrollView(
          child: PlanTimelineList(
            schedules: schedules,
            currentScheduleId: currentId,
          ),
        ),
      ),
      theme: QurafyTheme.light,
    );
  }

  // Nama Arab diambil dari tabel `quranSurahs`, bukan dari fixture.
  const fatihahArabic = 'الفاتحة';

  group('PlanTimelineList saat filter berganti', () {
    final todayOnly = [schedule(id: 's-1', dayNumber: 1, surah: 1)];
    final allDays = [
      schedule(id: 's-1', dayNumber: 1, surah: 1),
      schedule(id: 's-2', dayNumber: 2, surah: 2),
    ];

    testWidgets(
      'judul hari pertama kembali ke teks ayat setelah chip "Hari ini" ditutup',
      (tester) async {
        // 1. Mode "Hari ini": baris ini hari ini → judul berganti otomatis
        //    ke Arab setelah 3 detik.
        await tester.pumpWidget(buildList(todayOnly, currentId: 's-1'));
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();

        expect(
          find.text(fatihahArabic),
          findsOneWidget,
          reason: 'hari ini seharusnya menampilkan judul Arab',
        );

        // 2. Tutup chip → "Semua Jadwal". Tidak ada baris yang "hari ini".
        await tester.pumpWidget(buildList(allDays));
        await tester.pump();

        // Tanpa perbaikan, State lama dipakai ulang sehingga judul Arab tetap
        // menempel di baris pertama.
        expect(
          find.text(fatihahArabic),
          findsNothing,
          reason: 'judul Arab tidak boleh terbawa setelah filter "Hari ini" ditutup',
        );
        // `AnimatedSwitcher` menahan anak lama sebentar, jadi bisa ada lebih
        // dari satu Text yang identik saat transisi.
        expect(
          find.text('Surah 1 1 → 20'),
          findsWidgets,
          reason: 'baris pertama harus kembali menampilkan teks ayat',
        );
      },
    );

    testWidgets('timer judul Arab berhenti saat hari ini tidak lagi tampil', (
      tester,
    ) async {
      final nextOnly = [schedule(id: 's-2', dayNumber: 2, surah: 2)];

      await tester.pumpWidget(buildList(todayOnly, currentId: 's-1'));
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.text(fatihahArabic), findsOneWidget);

      // Ganti himpunan: tidak ada lagi jadwal hari ini.
      await tester.pumpWidget(buildList(nextOnly));
      await tester.pump();

      // Jalankan beberapa siklus lagi — timer lama tidak boleh mengubah judul
      // baris yang sudah tidak ditampilkan sebagai hari ini.
      await tester.pump(const Duration(seconds: 9));
      await tester.pump();

      expect(
        find.text(fatihahArabic),
        findsNothing,
        reason: 'timer lama harus berhenti saat filter "Hari ini" ditutup',
      );
    });
  });
}
