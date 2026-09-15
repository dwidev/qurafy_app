import 'package:equatable/equatable.dart';
import 'package:flutter_alice/core/alice_core.dart';
import 'package:qurafy_app/core/data/quran_data.dart';

import '../../../khatam/domain/entities/reading_position.dart';

class Verse extends Equatable {
  final int id;
  final int verseNumber;
  final String verseKey;
  final String textUthmani;
  final String translation;
  final int pageNumber;
  final int juzNumber;
  final String? audioUrl;

  const Verse({
    required this.id,
    required this.verseNumber,
    required this.verseKey,
    required this.textUthmani,
    required this.translation,
    required this.pageNumber,
    required this.juzNumber,
    this.audioUrl,
  });

  int get surahNumber {
    final parts = verseKey.split(':');
    if (parts.isNotEmpty) {
      final parsed = int.tryParse(parts.first);
      if (parsed != null && parsed > 0) return parsed;
    }

    return 0; // its not valid
  }

  ReadingPosition toReadingPosition() {
    final surah = surahNumber;
    final surahName = quranSurahs
        .firstWhereOrNull((e) => e.number == surah)
        ?.name;

    return ReadingPosition(
      page: pageNumber,
      surah: surah,
      verse: verseNumber,
      juz: juzNumber,
      surahName: surahName,
    );
  }

  @override
  List<Object?> get props => [
    id,
    verseNumber,
    verseKey,
    textUthmani,
    translation,
    pageNumber,
    juzNumber,
    audioUrl,
  ];
}
