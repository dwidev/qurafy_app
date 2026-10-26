import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';

/// Ringkasan satu window sholat pada arsip khatam: berapa sesi, berapa detik,
/// berapa halaman, dan porsinya terhadap total plan.
///
/// Window yang tidak punya bacaan sama sekali tidak dikirim server, jadi daftar
/// ini bisa lebih pendek dari tujuh window.
class KhatamPrayerWindowStat extends Equatable {
  const KhatamPrayerWindowStat({
    required this.key,
    required this.label,
    required this.sessions,
    required this.seconds,
    required this.pages,
    required this.sessionsPct,
    required this.secondsPct,
  });

  /// Kunci window: `subuh`, `dhuha`, `dzuhur`, `ashar`, `maghrib`, `isya`,
  /// atau `night`.
  final String key;

  /// Label siap tampil, mis. "Ba'da Subuh".
  final String label;

  final int sessions;
  final int seconds;
  final int pages;

  /// Porsi jumlah sesi terhadap total plan, dibulatkan ke bawah (0..100).
  final int sessionsPct;

  /// Porsi durasi terhadap total plan, dibulatkan ke bawah (0..100).
  final int secondsPct;

  @override
  List<Object?> get props => [
    key,
    label,
    sessions,
    seconds,
    pages,
    sessionsPct,
    secondsPct,
  ];
}

/// Total agregat satu arsip khatam.
///
/// Angka di sini dihitung dari **sesi**, jadi [pagesRead] bisa berbeda dari
/// `archive.pagesRead` yang menghitung halaman unik pada rentang plan.
class KhatamArchiveTotals extends Equatable {
  const KhatamArchiveTotals({
    required this.days,
    required this.completedDays,
    required this.missedDays,
    required this.unrecordedDays,
    required this.sessions,
    required this.totalReading,
    required this.pagesRead,
    required this.reflections,
    required this.avgSession,
    required this.longestSession,
    required this.mostReadWindow,
  });

  final int days;
  final int completedDays;
  final int missedDays;
  final int unrecordedDays;
  final int sessions;

  /// Total durasi baca plan ini (`totalReading` di contract §3.16).
  final ReadingDuration totalReading;
  final int pagesRead;

  /// Banyak hari yang punya refleksi. Dihitung sekali per hari, bukan per sesi.
  final int reflections;

  /// Rata-rata dan sesi terpanjang (`avgSession`, `longestSession`).
  ///
  /// Sudah dihitung backend sebagai objek durasi; UI memformatnya dari
  /// [ReadingDuration.seconds] seperti sebelumnya.
  final ReadingDuration avgSession;
  final ReadingDuration longestSession;

  /// Window sholat dengan bacaan terbanyak, mis. `subuh`. `null` bila tidak
  /// ada sesi sama sekali.
  final String? mostReadWindow;

  @override
  List<Object?> get props => [
    days,
    completedDays,
    missedDays,
    unrecordedDays,
    sessions,
    totalReading,
    pagesRead,
    reflections,
    avgSession,
    longestSession,
    mostReadWindow,
  ];
}
