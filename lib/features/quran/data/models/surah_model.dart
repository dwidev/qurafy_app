import '../../domain/entities/surah.dart';

class SurahModel extends Surah {
  const SurahModel({
    required super.number,
    required super.name,
    required super.arabicName,
    required super.translation,
    super.nameEn,
    super.nameId,
    super.translatedNameEn,
    super.translatedNameId,
    required super.totalVerses,
    required super.revelation,
    super.revelationOrder,
    super.bismillahPre,
  });

  factory SurahModel.fromJson(Map<String, dynamic> json) {
    final number = json['id'] as int? ?? 1;
    final name = json['nameSimple'] as String? ?? 'Surah $number';
    final arabicName = json['nameArabic'] as String? ?? '';
    final nameEn = json['nameEn'] as String?;
    final nameId = json['nameId'] as String?;

    String? trEn;
    String? trId;
    if (json['translatedName'] is Map<String, dynamic>) {
      final trMap = json['translatedName'] as Map<String, dynamic>;
      trEn = trMap['en'] as String?;
      trId = trMap['id'] as String?;
    }

    final translation = nameId ?? trId ?? nameEn ?? trEn ?? '';
    final totalVerses = json['versesCount'] as int? ?? 0;
    final revelation = json['revelationPlace'] as String? ?? '';
    final revelationOrder = json['revelationOrder'] as int?;
    final bismillahPre = json['bismillahPre'] as bool?;

    return SurahModel(
      number: number,
      name: name,
      arabicName: arabicName,
      translation: translation,
      nameEn: nameEn,
      nameId: nameId,
      translatedNameEn: trEn,
      translatedNameId: trId,
      totalVerses: totalVerses,
      revelation: revelation,
      revelationOrder: revelationOrder,
      bismillahPre: bismillahPre,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': number,
      'nameSimple': name,
      'nameArabic': arabicName,
      if (nameEn != null) 'nameEn': nameEn,
      if (nameId != null) 'nameId': nameId,
      'translatedName': {
        if (translatedNameEn != null || nameEn != null)
          'en': translatedNameEn ?? nameEn,
        if (translatedNameId != null || nameId != null)
          'id': translatedNameId ?? nameId,
      },
      'versesCount': totalVerses,
      'revelationPlace': revelation,
      if (revelationOrder != null) 'revelationOrder': revelationOrder,
      if (bismillahPre != null) 'bismillahPre': bismillahPre,
    };
  }
}
