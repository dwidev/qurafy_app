import '../../../quran/data/models/verse_model.dart';
import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/group_relay_slot_verses.dart';

class GroupRelaySlotVersesModel extends GroupRelaySlotVerses {
  const GroupRelaySlotVersesModel({
    required super.groupId,
    required super.slotId,
    required super.startPosition,
    required super.endPosition,
    required super.totalVerses,
    required super.verses,
    super.nextVerse,
  });

  factory GroupRelaySlotVersesModel.fromJson(Map<String, dynamic> json) {
    final groupId = json['groupId'] as String? ?? '';
    final slotId = json['slotId'] as String? ?? '';
    final totalVerses = json['totalVerses'] as int? ?? 0;

    final startPosition =
        _parsePosition(json['startPosition'] as Map<String, dynamic>?) ??
        const Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        );
    final endPosition =
        _parsePosition(json['endPosition'] as Map<String, dynamic>?) ??
        const Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        );

    final rawVerses = json['verses'] as List<dynamic>? ?? [];
    final verses = rawVerses
        .whereType<Map<String, dynamic>>()
        .map((e) => VerseModel.fromJson(e))
        .toList();

    NextVerseSlot? nextVerse;
    if (json['nextVerse'] is Map<String, dynamic>) {
      nextVerse = _parseNextVerse(json['nextVerse'] as Map<String, dynamic>);
    }

    return GroupRelaySlotVersesModel(
      groupId: groupId,
      slotId: slotId,
      startPosition: startPosition,
      endPosition: endPosition,
      totalVerses: totalVerses > 0 ? totalVerses : verses.length,
      verses: verses,
      nextVerse: nextVerse,
    );
  }

  static Position? _parsePosition(Map<String, dynamic>? json) {
    if (json == null) return null;

    return Position(
      page: json['page'] as int? ?? 0,
      surah: json['surah'] as int? ?? 0,
      verse: json['verse'] as int? ?? 0,
      juz: json['juz'] as int? ?? 0,
      surahNameId:
          json['surahNameId'] as String? ?? json['surahName'] as String? ?? '',
      surahNameArabic: json['surahNameArabic'] as String? ?? '',
    );
  }

  static NextVerseSlot _parseNextVerse(Map<String, dynamic> json) {
    final page = json['pageNumber'] as int? ?? 1;
    final surah = json['chapterId'] as int? ?? 1;
    final verse = json['verseNumber'] as int? ?? 1;
    final juz = json['juzNumber'] as int? ?? 1;
    final surahName = json['surahName'] as String? ?? '';
    final surahNameArabic = json['surahNameArabic'] as String?;
    final textUthmani = json['textUthmani'] as String? ?? '';
    final bismillahPre = json['bismillahPre'] as bool?;

    String? translation;
    if (json['translations'] is List &&
        (json['translations'] as List).isNotEmpty) {
      final first = (json['translations'] as List).first;
      translation = first is Map ? (first['text'] as String?) : null;
    }

    if (translation != null) {
      translation = translation.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
    }

    return NextVerseSlot(
      page: page,
      surah: surah,
      verse: verse,
      juz: juz,
      surahName: surahName,
      surahNameArabic: surahNameArabic,
      textUthmani: textUthmani,
      translation: translation,
      bismillahPre: bismillahPre,
    );
  }
}
