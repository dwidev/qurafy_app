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
          'duration': {
            'seconds': seconds,
            'minutes': (seconds / 60).round(),
            'hours': ((seconds / 60).round() / 60 * 10).round() / 10,
          },
          'pagesRead': pages,
          'isTargetMet': true,
        },
      ],
    };

    test('totalReading dan duration harian terbaca sebagai objek', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 1500));
      expect(recap.totalReading.seconds, 1500);
      expect(recap.totalReading.minutes, 25);
      expect(recap.dailyBreakdown.first.duration.minutes, 25);
    });

    test('hari dengan bacaan 6 detik tetap dihitung punya bacaan', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 6));
      final day = recap.dailyBreakdown.first;
      expect(day.duration.minutes, 0, reason: 'Dibulatkan server jadi 0 menit');
      expect(
        day.hasReading,
        isTrue,
        reason: 'Tapi seconds > 0 = ada aktivitas',
      );
    });

    test('hari tanpa bacaan sama sekali tidak dianggap punya bacaan', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 0, pages: 0));
      expect(recap.dailyBreakdown.first.hasReading, isFalse);
    });

    test('halaman terbaca tanpa durasi tetap dianggap punya bacaan', () {
      // `hasReading` sengaja memakai OR: halaman terbaca adalah bukti
      // aktivitas walau timer durasinya tidak tercatat.
      final recap = WeeklyRecapModel.fromJson(json(seconds: 0, pages: 3));
      expect(recap.dailyBreakdown.first.hasReading, isTrue);
    });

    test('toJson mengembalikan bentuk objek, bukan integer lama', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 1500));
      final out = recap.toJson();
      expect(out.containsKey('totalReading'), isTrue);
      expect(out.containsKey('totalDurationMinutes'), isFalse);
      final day = (out['dailyBreakdown'] as List).first as Map<String, dynamic>;
      expect(day.containsKey('duration'), isTrue);
      expect(day.containsKey('durationMinutes'), isFalse);
    });

    test('round-trip setara', () {
      final recap = WeeklyRecapModel.fromJson(json(seconds: 1500));
      expect(WeeklyRecapModel.fromJson(recap.toJson()), equals(recap));
    });
  });

  test('WeeklyDayStatus paused tetap terparse', () {
    expect(weeklyDayStatusFromJson('paused'), WeeklyDayStatus.paused);
  });
}
