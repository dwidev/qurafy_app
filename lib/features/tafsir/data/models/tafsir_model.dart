import '../../domain/entities/tafsir.dart';

class TafsirModel extends Tafsir {
  const TafsirModel({
    required super.source,
    required super.name,
    required super.language,
    required super.author,
    required super.attribution,
    required super.verseKey,
    super.verseKeyFrom,
    super.verseKeyTo,
    super.versesCount,
    required super.text,
  });

  factory TafsirModel.fromJson(Map<String, dynamic> json) {
    return TafsirModel(
      source: json['source'] as String? ?? '',
      name: json['name'] as String? ?? '',
      language: json['language'] as String? ?? '',
      author: json['author'] as String? ?? '',
      attribution: json['attribution'] as String? ?? '',
      verseKey: json['verseKey'] as String? ?? '',
      verseKeyFrom: json['verseKeyFrom'] as String?,
      verseKeyTo: json['verseKeyTo'] as String?,
      versesCount: json['versesCount'] as int?,
      text: json['text'] as String? ?? '',
    );
  }
}
