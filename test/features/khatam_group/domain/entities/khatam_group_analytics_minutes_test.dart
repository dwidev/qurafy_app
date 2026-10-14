import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_weekly_activity_bar.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_analytics.dart';

void main() {
  GroupWeeklyActivityBar bar(
    DateTime date, {
    required int groupMinutes,
    int personalMinutes = 0,
  }) => GroupWeeklyActivityBar(
    day: '',
    date: date,
    personalDurationMinutes: personalMinutes,
    groupDurationMinutes: groupMinutes,
    personalPagesRead: 0,
    groupPagesRead: 0,
    isToday: false,
  );

  KhatamGroupAnalytics analytics(List<GroupWeeklyActivityBar> weekly) =>
      KhatamGroupAnalytics(
        progress: const [],
        slots: const KhatamSlotBreakdown(
          done: 0,
          running: 0,
          scheduled: 0,
          missed: 0,
          open: 0,
        ),
        contributions: const [],
        memberDetails: const <KhatamMemberDetail>[],
        currentStreak: 0,
        longestStreak: 0,
        averagePortionsPerDay: 0,
        rangeStart: DateTime(2026, 10, 1),
        rangeEnd: DateTime(2026, 10, 14),
        weeklyActivity: weekly,
      );

  group('activityMinutesWeeks', () {
    // 28 Sep 2026 = Senin. 2 Okt = Jumat, 5 Okt = Senin minggu berikutnya.
    test('kelompok per minggu, Senin sebagai awal, selalu 7 hari', () {
      final a = analytics([
        bar(DateTime(2026, 10, 2), groupMinutes: 30),
        bar(DateTime(2026, 10, 5), groupMinutes: 45),
      ]);

      final weeks = a.activityMinutesWeeks;
      expect(weeks.length, 2);
      expect(weeks.first.start, DateTime(2026, 9, 28));
      expect(weeks.first.start.weekday, DateTime.monday);
      expect(weeks.first.days.length, 7);
      expect(weeks.last.start, DateTime(2026, 10, 5));
    });

    test('memakai menit GRUP, bukan menit pribadi', () {
      final a = analytics([
        bar(DateTime(2026, 10, 2), groupMinutes: 30, personalMinutes: 999),
      ]);

      // Jumat = indeks 4 pada minggu yang mulai Senin.
      expect(a.activityMinutesWeeks.first.days[4].groupMinutes, 30);
      expect(a.activityMinutesWeeks.first.totalMinutes, 30);
    });

    test('hari yang sama digabung (menit dijumlahkan)', () {
      final a = analytics([
        bar(DateTime(2026, 10, 2, 8), groupMinutes: 10),
        bar(DateTime(2026, 10, 2, 20), groupMinutes: 15),
      ]);

      expect(a.activityMinutesWeeks.first.days[4].groupMinutes, 25);
      expect(a.activityMinutesWeeks.single.totalMinutes, 25);
    });

    test('hari tanpa menit tetap 0 dan tak dihitung sebagai hari aktif', () {
      final a = analytics([bar(DateTime(2026, 10, 2), groupMinutes: 20)]);

      final week = a.activityMinutesWeeks.single;
      expect(week.days.length, 7);
      expect(week.activeDays, 1);
    });

    test('tanpa weeklyActivity → daftar kosong (bukan minggu kosong)', () {
      expect(analytics([]).activityMinutesWeeks, isEmpty);
    });
  });
}
