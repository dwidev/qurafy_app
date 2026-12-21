import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/ramadan/domain/entities/ramadan_plan_timing.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';

void main() {
  group('RamadanPlanTimingWindow', () {
    test('menyediakan jendela Ramadan 1448 H inklusif 8 Feb - 10 Mar 2027', () {
      expect(RamadanPlanTimingWindow.start, DateTime(2027, 2, 8));
      expect(RamadanPlanTimingWindow.end, DateTime(2027, 3, 10));
    });

    test(
      'isWithinRamadan menghormati batas inklusif dan menormalisasi jam',
      () {
        expect(
          RamadanPlanTimingWindow.isWithinRamadan(DateTime(2027, 2, 7, 23, 59)),
          isFalse,
        );
        expect(
          RamadanPlanTimingWindow.isWithinRamadan(DateTime(2027, 2, 8, 0, 0)),
          isTrue,
        );
        expect(
          RamadanPlanTimingWindow.isWithinRamadan(
            DateTime(2027, 2, 20, 14, 30),
          ),
          isTrue,
        );
        expect(
          RamadanPlanTimingWindow.isWithinRamadan(
            DateTime(2027, 3, 10, 23, 59),
          ),
          isTrue,
        );
        expect(
          RamadanPlanTimingWindow.isWithinRamadan(DateTime(2027, 3, 11, 0, 0)),
          isFalse,
        );
      },
    );

    test('RamadanPreviewMode.isRamadanSeason konsisten dengan RamadanPlanTimingWindow', () {
      final samples = [
        DateTime(2027, 2, 7),
        DateTime(2027, 2, 8),
        DateTime(2027, 2, 25),
        DateTime(2027, 3, 10, 23, 59),
        DateTime(2027, 3, 11),
      ];

      for (final date in samples) {
        expect(
          RamadanPreviewMode.isRamadanSeason(date),
          RamadanPlanTimingWindow.isWithinRamadan(date),
        );
      }
    });

    test('recommendedStart memakai hari ini jika di dalam Ramadan, selain itu awal Ramadan', () {
      expect(
        RamadanPlanTimingWindow.recommendedStart(
          DateTime(2026, 12, 21, 15, 30),
        ),
        DateTime(2027, 2, 8),
      );
      expect(
        RamadanPlanTimingWindow.recommendedStart(DateTime(2027, 2, 8, 9, 15)),
        DateTime(2027, 2, 8),
      );
      expect(
        RamadanPlanTimingWindow.recommendedStart(DateTime(2027, 2, 22, 18, 45)),
        DateTime(2027, 2, 22),
      );
      expect(
        RamadanPlanTimingWindow.recommendedStart(DateTime(2027, 3, 10, 23, 59)),
        DateTime(2027, 3, 10),
      );
      expect(
        RamadanPlanTimingWindow.recommendedStart(DateTime(2027, 3, 11, 8, 0)),
        DateTime(2027, 2, 8),
      );
    });
  });

  group('RamadanPlanTiming.resolve', () {
    test('target tepat di awal Ramadan (8 Feb 2027) -> duringRamadan', () {
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 1, 15),
          targetDate: DateTime(2027, 2, 8),
        ),
        RamadanPlanTiming.duringRamadan,
      );
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 2, 8),
        ),
        RamadanPlanTiming.duringRamadan,
      );
    });

    test('target di tengah atau tepat di akhir Ramadan (10 Mar 2027) -> duringRamadan', () {
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 3, 9),
        ),
        RamadanPlanTiming.duringRamadan,
      );
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 2, 9),
          targetDate: DateTime(2027, 3, 10),
        ),
        RamadanPlanTiming.duringRamadan,
      );
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 3, 10),
          targetDate: DateTime(2027, 3, 10),
        ),
        RamadanPlanTiming.duringRamadan,
      );
    });

    test('mulai sebelum Ramadan dengan target setelah akhir Ramadan -> afterRamadan', () {
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 1, 20),
          targetDate: DateTime(2027, 3, 11),
        ),
        RamadanPlanTiming.afterRamadan,
      );
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2026, 12, 21),
          targetDate: DateTime(2027, 3, 20),
        ),
        RamadanPlanTiming.afterRamadan,
      );
    });

    test('mulai di dalam Ramadan dengan target setelah akhir Ramadan -> afterRamadan', () {
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 3, 11),
        ),
        RamadanPlanTiming.afterRamadan,
      );
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 5, 8),
        ),
        RamadanPlanTiming.afterRamadan,
      );
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 3, 10),
          targetDate: DateTime(2027, 3, 11),
        ),
        RamadanPlanTiming.afterRamadan,
      );
    });

    test('mulai setelah akhir Ramadan -> none', () {
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 3, 11),
          targetDate: DateTime(2027, 4, 9),
        ),
        RamadanPlanTiming.none,
      );
    });

    test('target sebelum awal Ramadan -> none', () {
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 1, 1),
          targetDate: DateTime(2027, 2, 7),
        ),
        RamadanPlanTiming.none,
      );
    });

    test('mengabaikan komponen jam/menit saat klasifikasi batas tanggal', () {
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 2, 7, 23, 59, 59),
          targetDate: DateTime(2027, 2, 8, 0, 1, 0),
        ),
        RamadanPlanTiming.duringRamadan,
      );
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 3, 10, 23, 59, 59),
          targetDate: DateTime(2027, 3, 10, 0, 0, 1),
        ),
        RamadanPlanTiming.duringRamadan,
      );
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 3, 11, 0, 0, 1),
          targetDate: DateTime(2027, 4, 10, 12, 0, 0),
        ),
        RamadanPlanTiming.none,
      );
    });

    test('mengembalikan none jika target lebih awal dari start', () {
      expect(
        RamadanPlanTiming.resolve(
          startDate: DateTime(2027, 2, 15),
          targetDate: DateTime(2027, 2, 10),
        ),
        RamadanPlanTiming.none,
      );
    });

    test('badgeCode sesuai klasifikasi timing', () {
      expect(RamadanPlanTiming.duringRamadan.badgeCode, 'ramadan_khatam_2027');
      expect(RamadanPlanTiming.afterRamadan.badgeCode, 'ramadan_presence_2027');
      expect(RamadanPlanTiming.none.badgeCode, isNull);
    });
  });
}
