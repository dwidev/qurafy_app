import '../../domain/entities/inspiration_category.dart';

class InspirationCategoryModel extends InspirationCategory {
  const InspirationCategoryModel({
    required super.slug,
    required super.title,
    required super.description,
    super.quoteCount,
    super.coverAsset,
  });

  factory InspirationCategoryModel.fromJson(Map<String, dynamic> json) {
    return InspirationCategoryModel(
      slug: (json['slug'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      quoteCount: (json['quoteCount'] as num?)?.toInt() ?? 0,
      coverAsset: (json['coverAsset'] as String?) ?? '',
    );
  }
}

class InspirationVerseModel extends InspirationVerse {
  const InspirationVerseModel({
    required super.verseKey,
    required super.surahName,
    super.surahNameArabic,
    super.surahNumber,
    super.verseNumber,
    super.positionLabel,
    super.textUthmani,
    super.textImlaei,
    super.textIndopak,
    super.translation,
    super.reference,
  });

  factory InspirationVerseModel.fromJson(Map<String, dynamic> json) {
    return InspirationVerseModel(
      verseKey: (json['verseKey'] as String?) ?? '',
      surahName: (json['surahName'] as String?) ?? '',
      surahNameArabic: (json['surahNameArabic'] as String?) ?? '',
      surahNumber: (json['surahNumber'] as num?)?.toInt() ?? 0,
      verseNumber: (json['verseNumber'] as num?)?.toInt() ?? 0,
      positionLabel: (json['positionLabel'] as String?) ?? '',
      textUthmani: (json['textUthmani'] as String?) ?? '',
      textImlaei: (json['textImlaei'] as String?) ?? '',
      textIndopak: (json['textIndopak'] as String?) ?? '',
      translation: (json['translation'] as String?) ?? '',
      reference: (json['reference'] as String?) ?? '',
    );
  }
}

class InspirationTranslationResourceModel
    extends InspirationTranslationResource {
  const InspirationTranslationResourceModel({
    super.resourceId,
    super.language,
    super.attribution,
  });

  factory InspirationTranslationResourceModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return InspirationTranslationResourceModel(
      resourceId: (json['resourceId'] as num?)?.toInt() ?? 0,
      language: (json['language'] as String?) ?? '',
      attribution: (json['attribution'] as String?) ?? '',
    );
  }
}

class InspirationCategoryDetailModel extends InspirationCategoryDetail {
  const InspirationCategoryDetailModel({
    required super.slug,
    required super.title,
    required super.description,
    super.translationResource,
    super.verses,
  });

  factory InspirationCategoryDetailModel.fromJson(Map<String, dynamic> json) {
    final resource = json['translationResource'];
    final verses = json['verses'];

    return InspirationCategoryDetailModel(
      slug: (json['slug'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      translationResource: resource is Map<String, dynamic>
          ? InspirationTranslationResourceModel.fromJson(resource)
          : const InspirationTranslationResource(),
      verses: verses is List
          ? verses
                .whereType<Map<String, dynamic>>()
                .map(InspirationVerseModel.fromJson)
                .toList()
          : const [],
    );
  }
}
