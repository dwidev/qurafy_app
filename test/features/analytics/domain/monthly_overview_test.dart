import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_duration.dart';
import 'package:qurafy_app/features/analytics/domain/entities/monthly_overview.dart';

MonthlyOverview _overview({required List<MonthlyCalendarDayItem> calendar}) {
  return MonthlyOverview(
    month: 'Desember',
    year: 2026,
    monthLabel: 'Desember 2026',
    totalDuration: AnalyticsDuration.zero,
    totalPagesRead: 0,
    totalVersesRead: 0,
    juzEstimate: 0,
    completionPercentage: 42,
    weeksBreakdown: const [],
    calendar: calendar,
  );
}

MonthlyCalendarDayItem _day({
  required int day,
  int minutes = 0,
  int pages = 0,
  String status = 'missed',
}) {
  return MonthlyCalendarDayItem(
    date: DateTime(2026, 12, day),
    dayNumber: day,
    status: status,
    duration: AnalyticsDuration(
      seconds: minutes * 60,
      minutes: minutes,
      hours: minutes / 60,
    ),
    pagesRead: pages,
  );
}

void main() {
  test('activeDays menghitung hari yang benar-benar ada bacaan', () {
    final monthly = _overview(
      calendar: [
        _day(day: 1, minutes: 10, pages: 2, status: 'completed'),
        _day(day: 2, pages: 1, status: 'partial'),
        _day(day: 3),
        _day(day: 4, status: 'upcoming'),
      ],
    );

    // completionPercentage bukan hitungan hari; lencana kalender memakai ini.
    expect(monthly.activeDays, 2);
  });

  test('bulan tanpa bacaan memberi nol', () {
    final monthly = _overview(calendar: [_day(day: 1), _day(day: 2)]);

    expect(monthly.activeDays, 0);
  });
}
