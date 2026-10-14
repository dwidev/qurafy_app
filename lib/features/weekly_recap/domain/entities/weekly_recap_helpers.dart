bool isMonday(DateTime date) => date.weekday == DateTime.monday;

/// Jam berapa rekap pekan lalu boleh muncul di hari Senin. Pagi, setelah
/// subuh — sebelum itu rekap pekan sebelumnya masih terasa terlalu dini.
const int weeklyRecapUnlockHour = 6;

/// Gate tampil banner rekap: hanya Senin, dan baru sejak pukul 06:00 pagi.
/// Sebelum 06:00 rekap belum muncul; setelah lewat tengah malam Senin
/// berikutnya, [isMonday] sudah false, jadi banner hilang sendiri.
bool isWeeklyRecapVisible(DateTime date) {
  return isMonday(date) && date.hour >= weeklyRecapUnlockHour;
}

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
