bool isMonday(DateTime date) => date.weekday == DateTime.monday;

String formatWeekStart(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime weekStartOf(DateTime date) {
  final local = DateTime(date.year, date.month, date.day);
  final daysSinceMonday = (local.weekday - DateTime.monday) % 7;
  return local.subtract(Duration(days: daysSinceMonday));
}

DateTime previousWeekStart(DateTime date) {
  return weekStartOf(date).subtract(const Duration(days: 7));
}
