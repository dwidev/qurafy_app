import 'package:equatable/equatable.dart';

/// Satu kategori inspirasi pada katalog `GET /inspiration/categories`.
class InspirationCategory extends Equatable {
  final String slug;
  final String title;
  final String description;

  /// Jumlah ayat pada kategori (dipakai label "10 ayat").
  final int quoteCount;

  /// Nama aset cover dari server; bisa kosong bila app memakai peta slug.
  final String coverAsset;

  const InspirationCategory({
    required this.slug,
    required this.title,
    required this.description,
    this.quoteCount = 0,
    this.coverAsset = '',
  });

  @override
  List<Object?> get props => [slug, title, description, quoteCount, coverAsset];
}

/// Resource terjemahan yang dipakai kategori ini (dikirim sekali di detail).
class InspirationTranslationResource extends Equatable {
  final int resourceId;
  final String language;
  final String attribution;

  const InspirationTranslationResource({
    this.resourceId = 0,
    this.language = '',
    this.attribution = '',
  });

  @override
  List<Object?> get props => [resourceId, language, attribution];
}

/// Satu ayat pada detail kategori.
///
/// `translation` sudah mengikuti bahasa permintaan; app tidak memilih resource
/// sendiri di sini.
class InspirationVerse extends Equatable {
  final String verseKey;
  final String surahName;
  final String surahNameArabic;
  final int surahNumber;
  final int verseNumber;
  final String positionLabel;
  final String textUthmani;

  /// Varian huruf Imlaei dari BE. Dipakai kartu share karena sebagian ayat
  /// Uthmani memuat tanda (mis. U+06DF) yang tidak ada glifnya di font kartu.
  final String textImlaei;

  /// Varian IndoPak, dipakai kartu share saat font IndoPak aktif.
  final String textIndopak;

  final String translation;
  final String reference;

  const InspirationVerse({
    required this.verseKey,
    required this.surahName,
    this.surahNameArabic = '',
    this.surahNumber = 0,
    this.verseNumber = 0,
    this.positionLabel = '',
    this.textUthmani = '',
    this.textImlaei = '',
    this.textIndopak = '',
    this.translation = '',
    this.reference = '',
  });

  /// Teks Arab siap tampil: markup tajwid/footnote dibuang dan karakter PUA
  /// (penanda waqf yang tidak didukung font app) dihilangkan, sama seperti teks
  /// terjemahan di reader.
  String get displayText => _clean(textUthmani);

  /// Teks Arab untuk kartu share: Imlaei bila BE mengirimnya, fallback ke
  /// Uthmani bersih.
  String get shareArabicText => textImlaei.isEmpty ? displayText : textImlaei;

  /// Terjemahan siap tampil: tag HTML dan entitas dibuang.
  String get displayTranslation => _clean(translation);

  static String _clean(String text) {
    // Catatan kaki (footnote) dibuang utuh, bukan hanya tag-nya, supaya angka
    // kecil dari markup tidak ikut tampil. Tag lain cukup dilepas.
    final withoutFootnotes = text.replaceAll(
      RegExp(r'<sup[^>]*>.*?</sup>', caseSensitive: false, dotAll: true),
      '',
    );
    final withoutMarkup = withoutFootnotes.replaceAll(
      RegExp(r'<[^>]*>|&[^;]+;'),
      '',
    );
    final withoutPua = withoutMarkup.replaceAll(RegExp(r'[\uE000-\uF8FF]'), '');
    return withoutPua.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  }

  /// `"2:153"` → chapter 2, ayat 153.
  int get chapterNumber {
    final parsed = int.tryParse(verseKey.split(':').first);
    return parsed ?? surahNumber;
  }

  int get ayahNumber {
    final parts = verseKey.split(':');
    return parts.length > 1
        ? (int.tryParse(parts[1]) ?? verseNumber)
        : verseNumber;
  }

  @override
  List<Object?> get props => [
    verseKey,
    surahName,
    surahNameArabic,
    surahNumber,
    verseNumber,
    positionLabel,
    textUthmani,
    textImlaei,
    textIndopak,
    translation,
    reference,
  ];
}

/// Isi `GET /inspiration/categories/{slug}`.
class InspirationCategoryDetail extends Equatable {
  final String slug;
  final String title;
  final String description;
  final InspirationTranslationResource translationResource;
  final List<InspirationVerse> verses;

  const InspirationCategoryDetail({
    required this.slug,
    required this.title,
    required this.description,
    this.translationResource = const InspirationTranslationResource(),
    this.verses = const [],
  });

  @override
  List<Object?> get props => [
    slug,
    title,
    description,
    translationResource,
    verses,
  ];
}
