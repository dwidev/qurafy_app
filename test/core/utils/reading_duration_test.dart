import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/data/reading_duration_parser.dart';
import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/domain/entities/weekly_recap.dart';

void main() {
  group('readingDurationFromJson', () {
    test('membaca ketiga satuan apa adanya dari server', () {
      final d = readingDurationFromJson({
        'seconds': 900,
        'minutes': 15,
        'hours': 0.2,
      });
      expect(d.seconds, 900);
      expect(d.minutes, 15);
      expect(d.hours, 0.2);
    });

    test('null / field hilang → zero, tidak melempar', () {
      expect(readingDurationFromJson(null), ReadingDuration.zero);
      expect(readingDurationFromJson({'seconds': 5}), isA<ReadingDuration>());
      final partial = readingDurationFromJson({'seconds': 5});
      expect(partial.seconds, 5);
      expect(partial.minutes, 0);
      expect(partial.hours, 0.0);
    });

    test('bacaan <30 detik: minutes 0 tapi tetap "ada aktivitas"', () {
      final d = readingDurationFromJson({
        'seconds': 6,
        'minutes': 0,
        'hours': 0.0,
      });
      expect(d.minutes, 0, reason: 'Contract: tanpa minimum 1 menit');
      expect(d.isNotEmpty, isTrue, reason: 'Aktivitas dideteksi dari seconds');
      expect(d.isEmpty, isFalse);
    });

    test('durasi nol bukan aktivitas', () {
      const d = ReadingDuration.zero;
      expect(d.isNotEmpty, isFalse);
      expect(d.isEmpty, isTrue);
    });
  });

  group('weekly recap memakai objek durasi', () {
    Map<String, dynamic> json({int seconds = 0, int pages = 1}) => {
      'weekStart': '2026-09-28',
      'weekEnd': '2026-10-04',
      'weekLabel': 'x',
      'isEmpty': false,
      'totalReading': {
        'seconds': seconds,
        'minutes': (seconds / 60).round(),
        'hours': ((seconds / 60).round() / 60 * 10).round() / 10,
      },
      'totalPagesRead': 1,
      'activeDays': 1,
      'targetMetDays': 1,
      'missedDays': 0,
      'pausedDays': 0,
      'dailyBreakdown': [
        {
          'date': '2026-09-28',
          'dayName': 'Sen',
          'status': 'completed',
          'isTargetMet': true,
          // Angka harian hanya ada di `schedules[]` (contract §8.3).
          'schedules': [
            {
              'scope': 'personal',
              'duration': {
                'seconds': seconds,
                'minutes': (seconds / 60).round(),
                'hours': ((seconds / 60).round() / 60 * 10).round() / 10,
              },
              'pagesRead': pages,
              'sessionCount': seconds > 0 ? 1 : 0,
            },
          ],
        },
      ],
    };

    test('totalReading dan duration harian terbaca sebagai objek', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 1500));
      expect(recap.totalReading.seconds, 1500);
      expect(recap.totalReading.minutes, 25);
      expect(recap.dailyBreakdown.first.duration.minutes, 25);
    });

    test('menit harian dijumlah dari schedules[]', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 1500));
      final day = recap.dailyBreakdown.first;
      expect(day.durationMinutes, 25);
      expect(day.pagesRead, 1);
      // Jumlah `seconds` entri jadwal = total pekan — jaminan contract §8.3.
      expect(day.duration.seconds, recap.totalReading.seconds);
    });

    test('hari tanpa bacaan sama sekali tidak dianggap punya bacaan', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 0, pages: 0));
      expect(recap.dailyBreakdown.first.hasReading, isFalse);
    });

    test('toJson tidak lagi memancarkan field level hari yang dihapus', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 1500));
      final out = recap.toJson();
      expect(out.containsKey('totalReading'), isTrue);
      expect(out.containsKey('totalDurationMinutes'), isFalse);
      final day = (out['dailyBreakdown'] as List).first as Map<String, dynamic>;
      // §8.3 menghapus keempat field ini dari level hari; `toJson` tidak boleh
      // memfabrikasinya kembali, agar round-trip tidak menyembunyikan regresi.
      expect(day.containsKey('duration'), isFalse);
      expect(day.containsKey('groupDuration'), isFalse);
      expect(day.containsKey('pagesRead'), isFalse);
      expect(day.containsKey('groupPagesRead'), isFalse);
      // Angkanya tetap ada, di tempat yang benar.
      final schedule =
          (day['schedules'] as List).first as Map<String, dynamic>;
      expect(schedule.containsKey('duration'), isTrue);
      expect(schedule['duration']['seconds'], 1500);
    });

    test('round-trip setara', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 1500));
      expect(WeeklyRecapModel.fromJson(recap.toJson()), equals(recap));
    });
  });

  group('weekly recap personal vs grup', () {
    Map<String, dynamic> dur(int sec) => {
      'seconds': sec,
      'minutes': (sec / 60).round(),
      'hours': ((sec / 60).round() / 60 * 10).round() / 10,
    };

    Map<String, dynamic> payload({
      required int personalSec,
      required int groupSec,
      int personalPages = 3,
      int groupPages = 0,
    }) => {
      'weekStart': '2026-09-28',
      'weekEnd': '2026-10-04',
      'weekLabel': 'x',
      'isEmpty': false,
      'totalReading': dur(personalSec + groupSec),
      'totalPersonalReading': dur(personalSec),
      'totalGroupReading': dur(groupSec),
      'totalPagesRead': personalPages + groupPages,
      'totalPersonalPages': personalPages,
      'totalGroupPages': groupPages,
      'activeDays': 1,
      'targetMetDays': 1,
      'missedDays': 0,
      'pausedDays': 0,
      'dailyBreakdown': [
        {
          'date': '2026-09-28',
          'dayName': 'Sen',
          'status': 'completed',
          'isTargetMet': true,
          // Angka harian hidup di `schedules[]`. Entri hanya dikirim bila
          // scope-nya lolos ambang 60 detik (contract §8.3).
          'schedules': [
            if (personalSec >= 60)
              {
                'scope': 'personal',
                'duration': dur(personalSec),
                'pagesRead': personalPages,
                'sessionCount': 1,
              },
            if (groupSec >= 60)
              {
                'scope': 'group',
                'duration': dur(groupSec),
                'pagesRead': groupPages,
                'sessionCount': 1,
              },
          ],
        },
      ],
    };

    test('memisahkan total personal dan grup pekan', () {
      final recap = WeeklyRecapModel.fromJson(
        payload(personalSec: 1200, groupSec: 300, groupPages: 6),
      );
      expect(recap.totalPersonalReading.seconds, 1200);
      expect(recap.totalGroupReading.seconds, 300);
      expect(recap.totalReading.seconds, 1500);
      expect(recap.totalPersonalPages, 3);
      expect(recap.totalGroupPages, 6);
    });

    test('hari membawa segmen grup terpisah', () {
      final day = WeeklyRecapModel.fromJson(
        payload(personalSec: 1200, groupSec: 300, groupPages: 6),
      ).dailyBreakdown.first;

      expect(day.durationMinutes, 20, reason: 'segmen personal');
      expect(day.groupMinutes, 5, reason: 'segmen grup');
      expect(day.groupPagesRead, 6);
      expect(day.hasGroupReading, isTrue);
      // Jumlah kedua segmen = total pekan (jaminan §8.3).
      expect(day.duration.seconds + day.groupDuration.seconds, 1500);
    });

    test('hari personal murni tidak punya segmen grup', () {
      final day = WeeklyRecapModel.fromJson(
        payload(personalSec: 1200, groupSec: 0),
      ).dailyBreakdown.first;

      expect(day.hasGroupReading, isFalse);
      expect(day.groupMinutes, 0);
    });

    test('hari yang hanya berisi bacaan grup tetap hari aktif', () {
      // Grup tidak memenuhi target harian pribadi, tapi bukan hari kosong.
      final day = WeeklyRecapModel.fromJson(
        payload(personalSec: 0, groupSec: 600, personalPages: 0, groupPages: 4),
      ).dailyBreakdown.first;

      expect(day.durationMinutes, 0);
      expect(day.groupMinutes, 10);
      expect(day.hasReading, isTrue);
    });

    test('scope di bawah ambang 60 detik tidak dikirim server', () {
      // §8.3: scope dengan total < 60 detik dianggap tidak punya aktivitas —
      // entrinya hilang seluruhnya, jadi hari itu tidak menampilkan angka.
      final day = WeeklyRecapModel.fromJson(
        payload(personalSec: 40, groupSec: 0, personalPages: 5),
      ).dailyBreakdown.first;

      expect(day.schedules, isEmpty);
      expect(day.durationMinutes, 0);
      expect(day.hasReading, isFalse);
    });

    test('pekan tanpa grup: hasGroupReading false', () {
      final recap = WeeklyRecapModel.fromJson(
        payload(personalSec: 1200, groupSec: 0),
      );
      expect(recap.hasGroupReading, isFalse);
    });

    test('toJson mempertahankan total pekan & angka di schedules[]', () {
      final recap = WeeklyRecapModel.fromJson(
        payload(personalSec: 1200, groupSec: 300, groupPages: 6),
      );
      final out = recap.toJson();
      expect(out['totalPersonalReading'], isA<Map<String, dynamic>>());
      expect(out['totalGroupReading'], isA<Map<String, dynamic>>());
      expect(out['totalGroupPages'], 6);
      final day = (out['dailyBreakdown'] as List).first as Map<String, dynamic>;
      // Field level hari tidak lagi dipancarkan; angka grup ada di entri jadwal.
      expect(day.containsKey('groupDuration'), isFalse);
      expect(day.containsKey('groupPagesRead'), isFalse);
      final groupSchedule = (day['schedules'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((s) => s['scope'] == 'group');
      expect(groupSchedule['duration'], isA<Map<String, dynamic>>());
      expect(groupSchedule['duration']['seconds'], 300);
      expect(groupSchedule['pagesRead'], 6);
    });

    test('round-trip setara', () {
      final recap = WeeklyRecapModel.fromJson(
        payload(personalSec: 1200, groupSec: 300, groupPages: 6),
      );
      expect(WeeklyRecapModel.fromJson(recap.toJson()), equals(recap));
    });
  });

  test('WeeklyDayStatus paused tetap terparse', () {
    expect(weeklyDayStatusFromJson('paused'), WeeklyDayStatus.paused);
  });
}
