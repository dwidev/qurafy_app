/// Jendela tanggal kalender perkiraan musim Ramadan 1448 H (inklusif).
///
/// Menjadi sumber konstanta tunggal bagi penentuan musim Ramadan di aplikasi
/// maupun klasifikasi otomatis rencana khatam berdasarkan tanggal mulai dan
/// tanggal target.
///
/// TODO(ramadan-api): Ganti jendela perkiraan statis Ramadan 1448 H ini dengan
/// jadwal musim Ramadan resmi dari konfigurasi server.
class RamadanPlanTimingWindow {
  RamadanPlanTimingWindow._();

  /// Awal perkiraan Ramadan 1448 H (8 Februari 2027, inklusif).
  static final DateTime start = DateTime(2027, 2, 8);

  /// Akhir perkiraan Ramadan 1448 H (10 Maret 2027, inklusif).
  static final DateTime end = DateTime(2027, 3, 10);

  /// Menormalisasi [date] menjadi tanggal kalender saja (jam 00:00).
  static DateTime normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Mengembalikan `true` bila tanggal kalender [date] berada di dalam jendela
  /// Ramadan 1448 H secara inklusif ([start] s.d. [end]).
  static bool isWithinRamadan(DateTime date) {
    final day = normalizeDate(date);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  /// Menentukan tanggal mulai yang disarankan saat membuka alur rencana
  /// Ramadan pada [now].
  ///
  /// Bila [now] berada di dalam jendela Ramadan, memakai tanggal hari ini;
  /// di luar jendela Ramadan, memakai hari pertama Ramadan ([start]).
  static DateTime recommendedStart(DateTime now) {
    final day = normalizeDate(now);
    return isWithinRamadan(day) ? day : start;
  }
}

/// Klasifikasi posisi rencana khatam terhadap jendela Ramadan 1448 H.
enum RamadanPlanTiming {
  /// Tanggal target jatuh di dalam jendela Ramadan 1448 H (inklusif).
  duringRamadan,

  /// Tanggal target melewati akhir Ramadan, sementara rencana dimulai atau
  /// berjalan melewati jendela Ramadan.
  afterRamadan,

  /// Rentang rencana tidak bersinggungan dengan jendela Ramadan.
  none;

  /// Kode lencana Ramadan terkait klasifikasi ini, atau `null` bila rencana
  /// berada di luar jendela Ramadan.
  String? get badgeCode => switch (this) {
    RamadanPlanTiming.duringRamadan => 'ramadan_khatam_2027',
    RamadanPlanTiming.afterRamadan => 'ramadan_presence_2027',
    RamadanPlanTiming.none => null,
  };

  /// Mengklasifikasikan timing Ramadan secara otomatis dari [startDate] dan
  /// [targetDate] memakai perbandingan tanggal kalender (tahun/bulan/hari).
  static RamadanPlanTiming resolve({
    required DateTime startDate,
    required DateTime targetDate,
  }) {
    final start = RamadanPlanTimingWindow.normalizeDate(startDate);
    final target = RamadanPlanTimingWindow.normalizeDate(targetDate);

    if (target.isBefore(start)) {
      return RamadanPlanTiming.none;
    }
    if (RamadanPlanTimingWindow.isWithinRamadan(target)) {
      return RamadanPlanTiming.duringRamadan;
    }
    if (target.isAfter(RamadanPlanTimingWindow.end) &&
        !start.isAfter(RamadanPlanTimingWindow.end)) {
      return RamadanPlanTiming.afterRamadan;
    }
    return RamadanPlanTiming.none;
  }
}
