import 'package:equatable/equatable.dart';

class JuzMetadata extends Equatable {
  final int juz;
  final int surah;
  final int verse;
  final String surahName;
  final int startPage;
  final int globalVerseIndex;

  const JuzMetadata({
    required this.juz,
    required this.surah,
    required this.verse,
    required this.surahName,
    required this.startPage,
    required this.globalVerseIndex,
  });

  @override
  List<Object?> get props => [
    juz,
    surah,
    verse,
    surahName,
    startPage,
    globalVerseIndex,
  ];
}

class SurahMetadata extends Equatable {
  final int number;
  final String nameAr;
  final String nameEn;
  final int startPage;
  final int endPage;
  final int totalVerses;

  const SurahMetadata({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.startPage,
    required this.endPage,
    required this.totalVerses,
  });

  @override
  List<Object?> get props => [
    number,
    nameAr,
    nameEn,
    startPage,
    endPage,
    totalVerses,
  ];
}

class QuranMetadata extends Equatable {
  final int totalVerses;
  final int totalPages;
  final int totalJuz;
  final int totalSurahs;
  final List<JuzMetadata> juzList;
  final List<SurahMetadata> surahList;

  const QuranMetadata({
    required this.totalVerses,
    required this.totalPages,
    required this.totalJuz,
    required this.totalSurahs,
    required this.juzList,
    required this.surahList,
  });

  @override
  List<Object?> get props => [
    totalVerses,
    totalPages,
    totalJuz,
    totalSurahs,
    juzList,
    surahList,
  ];
}
