import '../../domain/entities/quran_metadata.dart';

class JuzMetadataModel extends JuzMetadata {
  const JuzMetadataModel({
    required super.juz,
    required super.surah,
    required super.verse,
    required super.surahName,
    required super.startPage,
    required super.globalVerseIndex,
  });

  factory JuzMetadataModel.fromJson(Map<String, dynamic> json) {
    return JuzMetadataModel(
      juz: json['juz'] as int? ?? 1,
      surah: json['surah'] as int? ?? 1,
      verse: json['verse'] as int? ?? 1,
      surahName:
          json['surahName'] as String? ?? json['surah_name'] as String? ?? '',
      startPage: json['startPage'] as int? ?? json['start_page'] as int? ?? 1,
      globalVerseIndex:
          json['globalVerseIndex'] as int? ??
          json['global_verse_index'] as int? ??
          1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'juz': juz,
      'surah': surah,
      'verse': verse,
      'surahName': surahName,
      'startPage': startPage,
      'globalVerseIndex': globalVerseIndex,
    };
  }
}

class SurahMetadataModel extends SurahMetadata {
  const SurahMetadataModel({
    required super.number,
    required super.nameAr,
    required super.nameEn,
    required super.startPage,
    required super.endPage,
    required super.totalVerses,
  });

  factory SurahMetadataModel.fromJson(Map<String, dynamic> json) {
    return SurahMetadataModel(
      number: json['number'] as int? ?? 1,
      nameAr: json['nameAr'] as String? ?? json['name_ar'] as String? ?? '',
      nameEn: json['nameEn'] as String? ?? json['name_en'] as String? ?? '',
      startPage: json['startPage'] as int? ?? json['start_page'] as int? ?? 1,
      endPage: json['endPage'] as int? ?? json['end_page'] as int? ?? 1,
      totalVerses:
          json['totalVerses'] as int? ?? json['total_verses'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'number': number,
      'nameAr': nameAr,
      'nameEn': nameEn,
      'startPage': startPage,
      'endPage': endPage,
      'totalVerses': totalVerses,
    };
  }
}

class QuranMetadataModel extends QuranMetadata {
  const QuranMetadataModel({
    required super.totalVerses,
    required super.totalPages,
    required super.totalJuz,
    required super.totalSurahs,
    required super.juzList,
    required super.surahList,
  });

  factory QuranMetadataModel.fromJson(Map<String, dynamic> json) {
    final rawJuz =
        json['juzList'] as List<dynamic>? ??
        json['juz_list'] as List<dynamic>? ??
        [];
    final rawSurahs =
        json['surahList'] as List<dynamic>? ??
        json['surah_list'] as List<dynamic>? ??
        [];

    final juzList = rawJuz
        .whereType<Map<String, dynamic>>()
        .map((e) => JuzMetadataModel.fromJson(e))
        .toList();

    final surahList = rawSurahs
        .whereType<Map<String, dynamic>>()
        .map((e) => SurahMetadataModel.fromJson(e))
        .toList();

    return QuranMetadataModel(
      totalVerses:
          json['totalVerses'] as int? ?? json['total_verses'] as int? ?? 6236,
      totalPages:
          json['totalPages'] as int? ?? json['total_pages'] as int? ?? 604,
      totalJuz: json['totalJuz'] as int? ?? json['total_juz'] as int? ?? 30,
      totalSurahs:
          json['totalSurahs'] as int? ?? json['total_surahs'] as int? ?? 114,
      juzList: juzList,
      surahList: surahList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalVerses': totalVerses,
      'totalPages': totalPages,
      'totalJuz': totalJuz,
      'totalSurahs': totalSurahs,
      'juzList': juzList.map((e) => (e as JuzMetadataModel).toJson()).toList(),
      'surahList': surahList
          .map((e) => (e as SurahMetadataModel).toJson())
          .toList(),
    };
  }
}
