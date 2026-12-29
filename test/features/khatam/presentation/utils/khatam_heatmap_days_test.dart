import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/widgets/qf_consistency_heatmap.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/presentation/utils/khatam_heatmap_days.dart';

void main() {
  final start = DateTime(2027, 1, 1);
  final end = DateTime(2027, 1, 10);
  final today = DateTime(2027, 1, 5);

  test(
    'tanggal haid yang hilang dari consistency tetap tampil status haid',
    () {
      final days = buildKhatamHeatmapDays(
        consistency: const [
          KhatamConsistencyDay(date: '2027-01-01', status: 'completed'),
          KhatamConsistencyDay(date: '2027-01-02', status: 'upcoming'),
          KhatamConsistencyDay(date: '2027-01-06', status: 'upcoming'),
        ],
        completedDateKeys: const {'2027-01-01'},
        haidDateKeys: const {'2027-01-03', '2027-01-04', '2027-01-05'},
        rangeStart: start,
        rangeEnd: end,
        totalDays: 10,
        daysDone: 1,
        today: today,
      );

      final byDay = {for (final d in days) d.date?.day: d};
      expect(byDay[3]?.status, QfHeatmapDayStatus.haid);
      expect(byDay[4]?.status, QfHeatmapDayStatus.haid);
      expect(byDay[5]?.status, QfHeatmapDayStatus.haid);
      expect(byDay[5]?.isToday, isTrue);
      expect(byDay[1]?.status, QfHeatmapDayStatus.completed);
    },
  );

  test('status server haid dihormati', () {
    final days = buildKhatamHeatmapDays(
      consistency: const [
        KhatamConsistencyDay(date: '2027-01-03', status: 'haid'),
      ],
      completedDateKeys: const {},
      haidDateKeys: const {},
      rangeStart: start,
      rangeEnd: end,
      totalDays: 10,
      daysDone: 0,
      today: today,
    );

    expect(days.single.status, QfHeatmapDayStatus.haid);
  });

  test('completedDateKeys menang atas status server haid', () {
    final days = buildKhatamHeatmapDays(
      consistency: const [
        KhatamConsistencyDay(date: '2027-01-03', status: 'haid'),
      ],
      completedDateKeys: const {'2027-01-03'},
      haidDateKeys: const {},
      rangeStart: start,
      rangeEnd: end,
      totalDays: 10,
      daysDone: 0,
      today: today,
    );

    expect(days.single.status, QfHeatmapDayStatus.completed);
  });

  test('hasil diurutkan berdasarkan tanggal', () {
    final days = buildKhatamHeatmapDays(
      consistency: const [
        KhatamConsistencyDay(date: '2027-01-06', status: 'upcoming'),
        KhatamConsistencyDay(date: '2027-01-01', status: 'completed'),
      ],
      completedDateKeys: const {'2027-01-01'},
      haidDateKeys: const {'2027-01-03'},
      rangeStart: start,
      rangeEnd: end,
      totalDays: 10,
      daysDone: 1,
      today: today,
    );

    expect(days.map((d) => d.date?.day).toList(), [1, 3, 6]);
  });
}
