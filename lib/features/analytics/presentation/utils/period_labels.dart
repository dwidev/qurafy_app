import 'package:intl/intl.dart';

String weekRangeLabel(DateTime weekStart, String locale) {
  final end = weekStart.add(const Duration(days: 6));
  if (weekStart.month == end.month && weekStart.year == end.year) {
    return '${weekStart.day} - ${end.day} ${_shortMonth(end.month, locale)} ${end.year}';
  }
  if (weekStart.year == end.year) {
    return '${weekStart.day} ${_shortMonth(weekStart.month, locale)} - '
        '${end.day} ${_shortMonth(end.month, locale)} ${end.year}';
  }
  return '${weekStart.day} ${_shortMonth(weekStart.month, locale)} ${weekStart.year} - '
      '${end.day} ${_shortMonth(end.month, locale)} ${end.year}';
}

String monthYearLabel(int month, int year, String locale) {
  return DateFormat('MMMM yyyy', locale).format(DateTime(year, month));
}

String _shortMonth(int month, String locale) {
  return DateFormat('MMM', locale).format(DateTime(2020, month));
}

DateTime startOfWeek(DateTime date) {
  final diff = date.weekday - 1;
  return DateTime(
    date.year,
    date.month,
    date.day,
  ).subtract(Duration(days: diff));
}
