import '../../domain/entities/verse.dart';

class VerseModel extends Verse {
  const VerseModel({
    required super.id,
    required super.verseNumber,
    required super.verseKey,
    required super.textUthmani,
    required super.translation,
    required super.pageNumber,
    required super.juzNumber,
    super.audioUrl,
  });

  factory VerseModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as int? ?? 0;
    final verseNumber =
        json['verse_number'] as int? ?? json['verseNumber'] as int? ?? 1;
    final verseKey =
        json['verse_key'] as String? ??
        json['verseKey'] as String? ??
        '1:$verseNumber';
    final textUthmani =
        json['text_uthmani'] as String? ??
        json['text'] as String? ??
        json['textUthmani'] as String? ??
        '';

    String translation = '';
    if (json['translations'] is List &&
        (json['translations'] as List).isNotEmpty) {
      final firstTr = (json['translations'] as List).first;
      if (firstTr is Map<String, dynamic>) {
        translation = firstTr['text'] as String? ?? '';
      } else {
        translation = firstTr.toString();
      }
    } else {
      translation = json['translation'] as String? ?? '';
    }

    // Bersihkan tag HTML dari terjemahan jika ada (seperti <sup>1</sup>)
    translation = translation.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');

    final pageNumber =
        json['page_number'] as int? ??
        json['page'] as int? ??
        json['pageNumber'] as int? ??
        1;
    final juzNumber =
        json['juz_number'] as int? ??
        json['juz'] as int? ??
        json['juzNumber'] as int? ??
        1;

    String? audioUrl;
    if (json['audio'] is Map<String, dynamic>) {
      audioUrl = (json['audio'] as Map<String, dynamic>)['url'] as String?;
    } else {
      audioUrl = json['audio_url'] as String? ?? json['audioUrl'] as String?;
    }

    return VerseModel(
      id: id,
      verseNumber: verseNumber,
      verseKey: verseKey,
      textUthmani: textUthmani,
      translation: translation,
      pageNumber: pageNumber,
      juzNumber: juzNumber,
      audioUrl: audioUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'verseNumber': verseNumber,
      'verseKey': verseKey,
      'textUthmani': textUthmani,
      'translation': translation,
      'pageNumber': pageNumber,
      'juzNumber': juzNumber,
      'audioUrl': audioUrl,
    };
  }
}
