String weekRangeLabel(DateTime weekStart) {
  final end = weekStart.add(const Duration(days: 6));
  if (weekStart.month == end.month && weekStart.year == end.year) {
    return '${weekStart.day} - ${end.day} ${_shortMonth(end.month)} ${end.year}';
  }
  if (weekStart.year == end.year) {
    return '${weekStart.day} ${_shortMonth(weekStart.month)} - '
        '${end.day} ${_shortMonth(end.month)} ${end.year}';
  }
  return '${weekStart.day} ${_shortMonth(weekStart.month)} ${weekStart.year} - '
      '${end.day} ${_shortMonth(end.month)} ${end.year}';
}

String monthYearLabel(int month, int year) {
  const names = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${names[month - 1]} $year';
}

String _shortMonth(int month) {
  const names = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return names[month - 1];
}

DateTime startOfWeek(DateTime date) {
  final diff = date.weekday - 1;
  return DateTime(
    date.year,
    date.month,
    date.day,
  ).subtract(Duration(days: diff));
}
