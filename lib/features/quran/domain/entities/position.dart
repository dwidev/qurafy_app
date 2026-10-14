import 'package:equatable/equatable.dart';

/// Posisi baca di dalam mushaf — satu bentuk wire seragam untuk seluruh
/// fitur (khatam personal, khatam bareng, analytics, weekly recap).
///
/// Acuan: `docs/api-contract.md` §3.1 dan §8.3 (posisi terpadu).
///
/// Semua field wajib hadir di wire; parser tetap toleran terhadap nilai
/// `null` agar tidak crash bila server lama mengirim data parsial.
class Position extends Equatable {
  final int page;
  final int surah;
  final int verse;
  final int juz;
  final String surahNameId;
  final String surahNameArabic;

  const Position({
    required this.page,
    required this.surah,
    required this.verse,
    required this.juz,
    required this.surahNameId,
    required this.surahNameArabic,
  });

  factory Position.fromJson(Map<String, dynamic> json) => Position(
        page: json['page'] as int? ?? 0,
        surah: json['surah'] as int? ?? 0,
        verse: json['verse'] as int? ?? 0,
        juz: json['juz'] as int? ?? 0,
        surahNameId: json['surahNameId'] as String? ?? '',
        surahNameArabic: json['surahNameArabic'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'page': page,
        'surah': surah,
        'verse': verse,
        'juz': juz,
        'surahNameId': surahNameId,
        'surahNameArabic': surahNameArabic,
      };

  @override
  List<Object?> get props => [
        page,
        surah,
        verse,
        juz,
        surahNameId,
        surahNameArabic,
      ];
}
