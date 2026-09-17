import '../../domain/entities/schedule_verses.dart';
import 'verse_model.dart';

class NextVerseModel extends NextVerse {
  const NextVerseModel({
    required super.page,
    required super.surah,
    required super.verse,
    required super.juz,
    required super.surahName,
    required super.textUthmani,
    super.translation,
  });

  factory NextVerseModel.fromJson(Map<String, dynamic> json) {
    final page = json['pageNumber'] as int? ?? 1;
    final surah = json['chapterId'] as int? ?? 1;
    final verse = json['verseNumber'] as int? ?? 1;
    final juz = json['juzNumber'] as int? ?? 1;
    final surahName = json['surahName'] as String? ?? '';
    final textUthmani = json['textUthmani'] as String? ?? '';

    String? translation;
    if (json['translations'] is List &&
        (json['translations'] as List).isNotEmpty) {
      final first = (json['translations'] as List).first;
      translation = first is Map ? (first['text'] as String?) : null;
    }

    if (translation != null) {
      translation = translation.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
    }

    return NextVerseModel(
      page: page,
      surah: surah,
      verse: verse,
      juz: juz,
      surahName: surahName,
      textUthmani: textUthmani,
      translation: translation,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pageNumber': page,
      'chapterId': surah,
      'verseNumber': verse,
      'juzNumber': juz,
      'surahName': surahName,
      'textUthmani': textUthmani,
      if (translation != null) 'translation': translation,
    };
  }
}

class ScheduleVersesModel extends ScheduleVerses {
  const ScheduleVersesModel({
    required super.scheduleId,
    required super.totalVerses,
    required super.verses,
    super.nextVerse,
  });

  factory ScheduleVersesModel.fromJson(Map<String, dynamic> json) {
    final scheduleId = json['scheduleId'] as String? ?? '';
    final totalVerses = json['totalVerses'] as int? ?? 0;

    final rawVerses = json['verses'] as List<dynamic>? ?? [];
    final verses = rawVerses
        .whereType<Map<String, dynamic>>()
        .map((e) => VerseModel.fromJson(e))
        .toList();

    NextVerseModel? nextVerse;
    if (json['nextVerse'] is Map<String, dynamic>) {
      nextVerse = NextVerseModel.fromJson(
        json['nextVerse'] as Map<String, dynamic>,
      );
    }

    return ScheduleVersesModel(
      scheduleId: scheduleId,
      totalVerses: totalVerses > 0 ? totalVerses : verses.length,
      verses: verses,
      nextVerse: nextVerse,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'scheduleId': scheduleId,
      'totalVerses': totalVerses,
      'verses': verses
          .map(
            (v) => v is VerseModel
                ? v.toJson()
                : {
                    'id': v.id,
                    'verseNumber': v.verseNumber,
                    'verseKey': v.verseKey,
                    'textUthmani': v.textUthmani,
                    'pageNumber': v.pageNumber,
                    'juzNumber': v.juzNumber,
                  },
          )
          .toList(),
      if (nextVerse != null)
        'nextVerse': nextVerse is NextVerseModel
            ? (nextVerse! as NextVerseModel).toJson()
            : {
                'pageNumber': nextVerse!.page,
                'chapterId': nextVerse!.surah,
                'verseNumber': nextVerse!.verse,
                'juzNumber': nextVerse!.juz,
                'surahName': nextVerse!.surahName,
                'textUthmani': nextVerse!.textUthmani,
                if (nextVerse!.translation != null)
                  'translation': nextVerse!.translation,
              },
    };
  }
}
