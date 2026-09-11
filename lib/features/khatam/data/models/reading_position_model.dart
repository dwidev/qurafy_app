import '../../domain/entities/reading_position.dart';

class ReadingPositionModel extends ReadingPosition {
  const ReadingPositionModel({
    super.page,
    super.surah,
    super.verse,
    super.juz,
    super.surahName,
  });

  factory ReadingPositionModel.fromJson(Map<String, dynamic> json) {
    return ReadingPositionModel(
      page: json['page'] as int?,
      surah: json['surah'] as int?,
      verse: json['verse'] as int?,
      juz: json['juz'] as int?,
      surahName: json['surahName'] as String? ?? json['surah_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (page != null) 'page': page,
      if (surah != null) 'surah': surah,
      if (verse != null) 'verse': verse,
      if (juz != null) 'juz': juz,
      if (surahName != null) 'surahName': surahName,
    };
  }

  Map<String, dynamic> toSnakeJson() {
    return {
      if (page != null) 'page': page,
      if (surah != null) 'surah': surah,
      if (verse != null) 'verse': verse,
      if (juz != null) 'juz': juz,
      if (surahName != null) 'surah_name': surahName,
    };
  }
}
