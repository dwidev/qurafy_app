import '../../domain/entities/schedule_verses.dart';
import 'verse_model.dart';

class NextVerseModel extends NextVerse {
  const NextVerseModel({
    required super.page,
    required super.surah,
    required super.verse,
    required super.juz,
    required super.surahName,
    super.surahNameArabic,
    required super.textUthmani,
    super.translation,
    super.translationCredit,
    super.bismillahPre,
  });

  factory NextVerseModel.fromJson(Map<String, dynamic> json) {
    final page = json['pageNumber'] as int? ?? 1;
    final surah = json['chapterId'] as int? ?? 1;
    final verse = json['verseNumber'] as int? ?? 1;
    final juz = json['juzNumber'] as int? ?? 1;
    final surahName = json['surahName'] as String? ?? '';
    final surahNameArabic = json['surahNameArabic'] as String?;
    final textUthmani = json['textUthmani'] as String? ?? '';
    final bismillahPre = json['bismillahPre'] as bool?;

    String? translation;
    var translationCredit = '';
    if (json['translations'] is List &&
        (json['translations'] as List).isNotEmpty) {
      final first = (json['translations'] as List).first;
      if (first is Map) {
        translation = first['text'] as String?;
        final attribution = (first['attribution'] as String?)?.trim() ?? '';
        final author = (first['author'] as String?)?.trim() ?? '';
        final resourceName = (first['name'] as String?)?.trim() ?? '';
        translationCredit = attribution.isNotEmpty
            ? attribution
            : author.isNotEmpty
            ? author
            : resourceName;
      }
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
      surahNameArabic: surahNameArabic,
      textUthmani: textUthmani,
      translation: translation,
      translationCredit: translationCredit,
      bismillahPre: bismillahPre,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pageNumber': page,
      'chapterId': surah,
      'verseNumber': verse,
      'juzNumber': juz,
      'surahName': surahName,
      if (surahNameArabic != null) 'surahNameArabic': surahNameArabic,
      'textUthmani': textUthmani,
      if (translation != null) 'translation': translation,
      if (bismillahPre != null) 'bismillahPre': bismillahPre,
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
