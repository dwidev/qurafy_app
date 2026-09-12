import 'package:equatable/equatable.dart';

import 'verse.dart';

class NextVerse extends Equatable {
  final int page;
  final int surah;
  final int verse;
  final int juz;
  final String surahName;
  final String textUthmani;
  final String? translation;

  const NextVerse({
    required this.page,
    required this.surah,
    required this.verse,
    required this.juz,
    required this.surahName,
    required this.textUthmani,
    this.translation,
  });

  @override
  List<Object?> get props => [
    page,
    surah,
    verse,
    juz,
    surahName,
    textUthmani,
    translation,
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
