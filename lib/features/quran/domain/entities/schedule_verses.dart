import 'package:equatable/equatable.dart';

import 'verse.dart';

class NextVerse extends Equatable {
  final int page;
  final int surah;
  final int verse;
  final int juz;
  final String surahName;
  final String? surahNameArabic;
  final String textUthmani;
  final String? translation;

  /// Kredit resource terjemahan di atas (atribusi lisensi, lalu penulis, lalu
  /// nama resource). Kosong = tidak ditampilkan.
  final String translationCredit;

  final bool? bismillahPre;

  const NextVerse({
    required this.page,
    required this.surah,
    required this.verse,
    required this.juz,
    required this.surahName,
    this.surahNameArabic,
    required this.textUthmani,
    this.translation,
    this.translationCredit = '',
    this.bismillahPre,
  });

  @override
  List<Object?> get props => [
    page,
    surah,
    verse,
    juz,
    surahName,
    surahNameArabic,
    textUthmani,
    translation,
    translationCredit,
    bismillahPre,
  ];
}

class ScheduleVerses extends Equatable {
  final String scheduleId;
  final int totalVerses;
  final List<Verse> verses;
  final NextVerse? nextVerse;

  const ScheduleVerses({
    required this.scheduleId,
    required this.totalVerses,
    required this.verses,
    this.nextVerse,
  });

  @override
  List<Object?> get props => [scheduleId, totalVerses, verses, nextVerse];
}
