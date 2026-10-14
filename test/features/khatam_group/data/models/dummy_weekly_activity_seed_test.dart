import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/data/models/dummy_weekly_activity_seed.dart';

void main() {
  group('dummyWeeklyActivity (seed sementara)', () {
    // Rabu 7 Okt 2026 → Senin minggu itu = 5 Okt 2026.
    final today = DateTime(2026, 10, 7, 15, 30);

    test('menghasilkan hari dari Senin 4 minggu terakhir sampai hari ini', () {
      final bars = dummyWeeklyActivity(today: today);

      final dates = bars.map((b) => DateTime.parse(b['date'] as String)).toList();
      // Hari pertama = Senin 4 minggu lalu (5 Okt − 21 hari = 14 Sep).
      expect(dates.first, DateTime(2026, 9, 14));
      expect(dates.first.weekday, DateTime.monday);
      // Hari terakhir = hari ini.
      expect(dates.last, DateTime(2026, 10, 7));
    });

    test('tak ada hari di masa depan', () {
      final bars = dummyWeeklyActivity(today: today);
      final todayMidnight = DateTime(2026, 10, 7);
      for (final b in bars) {
        final d = DateTime.parse(b['date'] as String);
        expect(d.isAfter(todayMidnight), isFalse);
      }
    });

    test('hari ini ditandai isToday, hari lain tidak', () {
      final bars = dummyWeeklyActivity(today: today);
      final todayBars = bars.where((b) => b['isToday'] == true).toList();
      expect(todayBars.length, 1);
      expect(DateTime.parse(todayBars.single['date'] as String), DateTime(2026, 10, 7));
    });

    test('angka grup terisi, angka pribadi 0 (tak mengarang di panel lain)', () {
      final bars = dummyWeeklyActivity(today: today);
      expect(bars.any((b) => (b['groupDurationMinutes'] as int) > 0), isTrue);
      expect(bars.every((b) => b['personalDurationMinutes'] == 0), isTrue);
      expect(bars.every((b) => b['groupPagesRead'] == 0), isTrue);
    });

    test('ada variasi antar-minggu (termasuk hari 0 menit)', () {
      final bars = dummyWeeklyActivity(today: today);
      final minutes = bars.map((b) => b['groupDurationMinutes'] as int).toList();
      expect(minutes.toSet().length, greaterThan(1)); // tak seragam
      expect(minutes.contains(0), isTrue); // ada hari sepi
    });
  });
}
