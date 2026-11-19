/// Pembagian hafalan satu surah ke dalam beberapa hari.
///
/// Pengguna hanya memilih surah dan tempo (mis. 30 hari). Pembagian ayat per
/// hari dihitung di sini, bukan di layar, supaya dashboard dan layar sesi
/// membaca jadwal yang sama. Modul ini murni Dart tanpa Flutter/Dio.
library;

class HifzScheduleDay {
  final int day;
  final int startAyah;
  final int endAyah;

  const HifzScheduleDay({
    required this.day,
    required this.startAyah,
    required this.endAyah,
  });

  int get ayatCount => endAyah - startAyah + 1;
}

class HifzSchedule {
  /// Jumlah ayat yang dihafal tiap hari. Hari terakhir bisa lebih sedikit.
  final int ayatPerDay;
  final List<HifzScheduleDay> days;

  const HifzSchedule({required this.ayatPerDay, required this.days});

  int get totalDays => days.length;
}

/// Membagi [totalVerses] ayat ke target [targetDays] hari.
///
/// Ayat per hari dibulatkan ke atas, jadi tempo yang lebih longgar dari jumlah
/// ayat menghasilkan satu ayat per hari dan rencana selesai lebih awal —
/// [days] yang lebih pendek dari [targetDays] adalah hasil yang benar, bukan
/// kesalahan.
HifzSchedule buildHifzSchedule({
  required int totalVerses,
  required int targetDays,
}) {
  if (totalVerses < 1) {
    throw ArgumentError.value(totalVerses, 'totalVerses', 'harus >= 1');
  }

  final days = targetDays < 1 ? 1 : targetDays;
  final ayatPerDay = (totalVerses / days).ceil();

  final schedule = <HifzScheduleDay>[];
  var start = 1;
  while (start <= totalVerses) {
    final end = (start + ayatPerDay - 1).clamp(1, totalVerses);
    schedule.add(
      HifzScheduleDay(day: schedule.length + 1, startAyah: start, endAyah: end),
    );
    start = end + 1;
  }

  return HifzSchedule(ayatPerDay: ayatPerDay, days: schedule);
}
