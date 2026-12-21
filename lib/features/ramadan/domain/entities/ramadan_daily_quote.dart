import 'package:equatable/equatable.dart';

/// Doa atau ayat pilihan harian yang menemani pengguna di Hub Ramadan.
class RamadanDailyQuote extends Equatable {
  final int day;
  final String arabicText;
  final String translationId;
  final String translationEn;
  final String reference;

  const RamadanDailyQuote({
    required this.day,
    required this.arabicText,
    required this.translationId,
    required this.translationEn,
    required this.reference,
  });

  /// Mengembalikan teks terjemahan sesuai kode bahasa aktif (`id` atau `en`).
  String translationForLocale(String languageCode) =>
      languageCode.toLowerCase().startsWith('en')
      ? translationEn
      : translationId;

  @override
  List<Object?> get props => [
    day,
    arabicText,
    translationId,
    translationEn,
    reference,
  ];
}
