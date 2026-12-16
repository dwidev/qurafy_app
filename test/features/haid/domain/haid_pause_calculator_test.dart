import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_pause.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_period.dart';

void main() {
  group('HaidPauseCalculator', () {
    test('H = tanggal mulai + lama haid - 1', () {
      final end = HaidPauseCalculator.estimatedEnd(
        startedOn: DateTime(2026, 12, 10, 21, 30),
        periodLengthDays: 5,
      );

      expect(end, DateTime(2026, 12, 14));
    });

    test('hari ke-N memakai selisih tanggal kalender', () {
      expect(
        HaidPauseCalculator.dayNumber(
          startedOn: DateTime(2026, 12, 10),
          today: DateTime(2026, 12, 10, 23, 59),
        ),
        1,
      );
      expect(
        HaidPauseCalculator.dayNumber(
          startedOn: DateTime(2026, 12, 10),
          today: DateTime(2026, 12, 16),
        ),
        7,
      );
    });

    test('durasi aktual inklusif dan deteksi selesai lebih cepat', () {
      final end = HaidPauseCalculator.estimatedEnd(
        startedOn: DateTime(2026, 12, 10),
        periodLengthDays: 6,
      );
      expect(end, DateTime(2026, 12, 15));
      expect(
        HaidPauseCalculator.actualDurationDays(
          startedOn: DateTime(2026, 12, 10),
          endedOn: DateTime(2026, 12, 13),
        ),
        4,
      );
      expect(
        HaidPauseCalculator.endsEarlierThanEstimate(
          endedOn: DateTime(2026, 12, 14),
          estimatedEnd: end,
        ),
        isTrue,
      );
      expect(
        HaidPauseCalculator.endsEarlierThanEstimate(
          endedOn: DateTime(2026, 12, 15),
          estimatedEnd: end,
        ),
        isFalse,
      );
    });

    test('haidDateKeys menandai periode selesai dan aktif sampai hari ini', () {
      final periods = [
        HaidPeriod(
          id: '1',
          startedOn: DateTime(2026, 12, 1),
          endedOn: DateTime(2026, 12, 3),
        ),
        HaidPeriod(id: '2', startedOn: DateTime(2026, 12, 10)),
      ];

      final keys = HaidPauseCalculator.haidDateKeys(
        periods,
        today: DateTime(2026, 12, 12),
      );

      expect(keys, {
        '2026-12-01',
        '2026-12-02',
        '2026-12-03',
        '2026-12-10',
        '2026-12-11',
        '2026-12-12',
      });
    });
  });
}
