import 'package:equatable/equatable.dart';

/// Tujuan bacaan hari ini untuk mode Khatam Bersama.
///
/// Satu bagian yang sama dibaca bersama-sama (bukan dibagi per anggota).
class KhatamBersamaToday extends Equatable {
  final int dayNumber;

  /// Rentang ayat tujuan hari ini, mis. "Al-Baqarah 1 – 20".
  final String verseRange;

  /// Data terstruktur tujuan, supaya kartu bisa menampilkan nama surah Arab,
  /// halaman, juz, dan jumlah ayat tanpa mem-parsing [verseRange].
  final int? startSurah;
  final int? startVerse;
  final int? endSurah;
  final int? endVerse;
  final int? startPage;
  final int? endPage;
  final int? startJuz;
  final int? verseCount;

  /// Apakah pengguna sudah menuntaskan bacaan hari ini.
  final bool isDone;

  const KhatamBersamaToday({
    required this.dayNumber,
    required this.verseRange,
    this.startSurah,
    this.startVerse,
    this.endSurah,
    this.endVerse,
    this.startPage,
    this.endPage,
    this.startJuz,
    this.verseCount,
    this.isDone = false,
  });

  KhatamBersamaToday copyWith({bool? isDone}) {
    return KhatamBersamaToday(
      dayNumber: dayNumber,
      verseRange: verseRange,
      startSurah: startSurah,
      startVerse: startVerse,
      endSurah: endSurah,
      endVerse: endVerse,
      startPage: startPage,
      endPage: endPage,
      startJuz: startJuz,
      verseCount: verseCount,
      isDone: isDone ?? this.isDone,
    );
  }

  @override
  List<Object?> get props => [
    dayNumber,
    verseRange,
    startSurah,
    startVerse,
    endSurah,
    endVerse,
    startPage,
    endPage,
    startJuz,
    verseCount,
    isDone,
  ];
}

/// Kemajuan kelompok mode Bersama — **hanya** angka agregat.
///
/// UI tidak pernah menampilkan daftar siapa yang sudah/belum membaca
/// (`docs/khatam-group-ui.md` §8). Cukup "M dari N".
class KhatamBersamaAggregate extends Equatable {
  final int doneCount;
  final int totalCount;

  const KhatamBersamaAggregate({
    required this.doneCount,
    required this.totalCount,
  });

  /// Seluruh anggota tuntas → layar menampilkan keadaan "selesai bersama".
  bool get isAllDone => totalCount > 0 && doneCount >= totalCount;

  String get label =>
      '$doneCount dari $totalCount anggota sudah menuntaskan bacaan hari ini';

  @override
  List<Object?> get props => [doneCount, totalCount];
}
