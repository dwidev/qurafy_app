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
    final page =
        json['page'] as int? ??
        json['page_number'] as int? ??
        (json['data'] is Map ? json['data']['page_number'] as int? : null) ??
        1;
    final surah =
        json['surah'] as int? ??
        json['chapter'] as int? ??
        json['surah_number'] as int? ??
        1;
    final verse =
        json['verse'] as int? ??
        json['verse_number'] as int? ??
        (json['data'] is Map ? json['data']['verse_number'] as int? : null) ??
        1;
    final juz =
        json['juz'] as int? ??
        json['juz_number'] as int? ??
        (json['data'] is Map ? json['data']['juz_number'] as int? : null) ??
        1;
    final surahName =
        json['surahName'] as String? ?? json['surah_name'] as String? ?? '';
    final textUthmani =
        json['textUthmani'] as String? ??
        json['text_uthmani'] as String? ??
        (json['data'] is Map
            ? json['data']['text_uthmani'] as String?
            : null) ??
        '';

    String? translation;
    if (json['translation'] is String) {
      translation = json['translation'] as String;
    } else if (json['translations'] is List &&
        (json['translations'] as List).isNotEmpty) {
      final first = (json['translations'] as List).first;
      translation = first is Map
          ? (first['text'] as String?)
          : first.toString();
    } else if (json['data'] is Map) {
      final data = json['data'] as Map<String, dynamic>;
      if (data['translation'] is String) {
        translation = data['translation'] as String;
      } else if (data['translations'] is List &&
          (data['translations'] as List).isNotEmpty) {
        final first = (data['translations'] as List).first;
        translation = first is Map
            ? (first['text'] as String?)
            : first.toString();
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
      textUthmani: textUthmani,
      translation: translation,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'page': page,
      'surah': surah,
      'verse': verse,
      'juz': juz,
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
    final scheduleId =
        json['scheduleId'] as String? ?? json['id'] as String? ?? '';
    final totalVerses =
        json['totalVerses'] as int? ?? json['total_verses'] as int? ?? 0;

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
    } else if (json['next_verse'] is Map<String, dynamic>) {
      nextVerse = NextVerseModel.fromJson(
        json['next_verse'] as Map<String, dynamic>,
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
                    'translation': v.translation,
                    'pageNumber': v.pageNumber,
                    'juzNumber': v.juzNumber,
                    'audioUrl': v.audioUrl,
                  },
          )
          .toList(),
      if (nextVerse != null)
        'nextVerse': nextVerse is NextVerseModel
            ? (nextVerse! as NextVerseModel).toJson()
            : {
                'page': nextVerse!.page,
                'surah': nextVerse!.surah,
                'verse': nextVerse!.verse,
                'juz': nextVerse!.juz,
                'surahName': nextVerse!.surahName,
                'textUthmani': nextVerse!.textUthmani,
                if (nextVerse!.translation != null)
                  'translation': nextVerse!.translation,
              },
    };
  }
}
