import '../../domain/entities/surah.dart';

class SurahModel extends Surah {
  const SurahModel({
    required super.number,
    required super.name,
    required super.arabicName,
    required super.translation,
    required super.totalVerses,
    required super.revelation,
  });

  factory SurahModel.fromJson(Map<String, dynamic> json) {
    // Mendukung shape standar Quran.com v4 proxy maupun custom backend DTO
    final number =
        json['id'] as int? ??
        json['number'] as int? ??
        json['chapter_number'] as int? ??
        1;
    final name =
        json['name_simple'] as String? ??
        json['name'] as String? ??
        'Surah $number';
    final arabicName =
        json['name_arabic'] as String? ??
        json['arabic_name'] as String? ??
        json['arabicName'] as String? ??
        '';

    String translation = '';
    if (json['translated_name'] is Map<String, dynamic>) {
      translation =
          (json['translated_name'] as Map<String, dynamic>)['name']
              as String? ??
          '';
    } else {
      translation =
          json['translation'] as String? ??
          json['translated_name'] as String? ??
          '';
    }

    final totalVerses =
        json['verses_count'] as int? ??
        json['total_verses'] as int? ??
        json['totalVerses'] as int? ??
        0;
    final revelation =
        json['revelation_place'] as String? ??
        json['revelation'] as String? ??
        'makkah';

    return SurahModel(
      number: number,
      name: name,
      arabicName: arabicName,
      translation: translation,
      totalVerses: totalVerses,
      revelation: revelation.toLowerCase() == 'madinah'
          ? 'Madaniyah'
          : 'Makkiyah',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'number': number,
      'name': name,
      'arabicName': arabicName,
      'translation': translation,
      'totalVerses': totalVerses,
      'revelation': revelation,
    };
  }
}
