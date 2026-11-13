/// Data yang dibawa ke layar ringkasan sesi tilawah.
///
/// Semua angka berasal dari sesi yang baru saja disimpan — bukan panggilan API
/// baru — supaya layar ini tetap benar walau jaringan sedang lambat.
class SessionSummaryParams {
  /// Lama membaca sesi ini, dibulatkan ke menit.
  final int durationMinutes;

  /// Jumlah halaman mushaf yang dilewati sesi ini.
  final int pagesRead;

  /// Posisi terakhir yang dibaca, mis. "An-Nisa · 4:24".
  final String positionLabel;

  /// Rentang bacaan sesi ini, mis. "An-Nisa 1 → An-Nisa 24".
  final String sessionRange;

  /// Nama surah & nomor ayat terakhir, dipakai kartu bagikan.
  final String surahName;
  final String surahNameArabic;
  final String surahNumber;
  final String verseLabel;

  final int juzNumber;

  /// Streak rencana saat sesi disimpan, bila pemanggil mengetahuinya.
  final int? streakDays;

  /// Meta rencana untuk kartu bagikan.
  final String? planName;
  final int? dayNumber;
  final int? totalDays;

  final DateTime completedAt;

  const SessionSummaryParams({
    required this.durationMinutes,
    required this.pagesRead,
    required this.positionLabel,
    required this.sessionRange,
    required this.surahName,
    required this.surahNameArabic,
    required this.surahNumber,
    required this.verseLabel,
    required this.juzNumber,
    this.streakDays,
    this.planName,
    this.dayNumber,
    this.totalDays,
    required this.completedAt,
  });
}
