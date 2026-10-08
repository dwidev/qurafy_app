import '../../../quran/domain/entities/position.dart';

/// DTO untuk [Position] (`docs/api-contract.md` §3.1).
///
/// Karena field wire bersifat wajib, parser tetap toleran: nilai `null`
/// dikembalikan ke default (`0`/`''`) supaya klien tidak crash pada
/// respons server lama yang masih parsial.
class ReadingPositionModel extends Position {
  const ReadingPositionModel({
    required super.page,
    required super.surah,
    required super.verse,
    required super.juz,
    required super.surahNameId,
    required super.surahNameArabic,
  });

  /// Konstruktor fallback dengan nilai default — dipakai saat respons server
  /// tidak menyertakan posisi (mis. `null`/bukan `Map`). Menjaga field wajib
  /// [Position] tetap terisi sehingga kompilasi & runtime tetap aman.
  const ReadingPositionModel.empty()
      : super(
          page: 0,
          surah: 0,
          verse: 0,
          juz: 0,
          surahNameId: '',
          surahNameArabic: '',
        );

  /// Konstruktor minimal: hanya nomor halaman diisi, field lain default.
  /// Dipakai sebagai fallback parsial saat parsing data lama.
  const ReadingPositionModel.onlyPage(int page)
      : super(
          page: page,
          surah: 0,
          verse: 0,
          juz: 0,
          surahNameId: '',
          surahNameArabic: '',
        );

  factory ReadingPositionModel.fromJson(Map<String, dynamic> json) {
    return ReadingPositionModel(
      page: json['page'] as int? ?? 0,
      surah: json['surah'] as int? ?? 0,
      verse: json['verse'] as int? ?? 0,
      juz: json['juz'] as int? ?? 0,
      surahNameId: json['surahNameId'] as String? ?? '',
      surahNameArabic: json['surahNameArabic'] as String? ?? '',
    );
  }
}
