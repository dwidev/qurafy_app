import '../constants/share_card_constants.dart';
import '../utils/share_card_date_label.dart';
import 'share_card_stat.dart';

part 'share_card_session_data.dart';

/// Isi satu kartu bagikan.
///
/// Dua jenis kartu punya model sendiri-sendiri: kartu **ayat** berpusat pada
/// teks, kartu **hasil tilawah** berpusat pada capaian. Yang dibagi hanya
/// tanggal dan baris sumber, sehingga tidak ada lagi field kosong yang saling
/// menumpang (mis. teks ayat kosong di kartu tilawah).
sealed class ShareCardData {
  final String dateLabel;

  const ShareCardData({required this.dateLabel});

  /// Kalimat kecil di footer kartu.
  String get sourceLabel;

  /// Teks yang dikirim lewat aksi "Bagikan".
  String get shareText;
}

/// Kartu satu ayat: teks Arab + terjemahan.
final class ShareCardVerseData extends ShareCardData {
  final String surahName;
  final String surahNameArabic;
  final String surahNumber;
  final String verseLabel;
  final String arabicText;

  /// Varian teks Arab khusus IndoPak (punya penanda waqf sendiri). Kosong
  /// berarti kartu memakai [arabicText] untuk semua font.
  final String arabicTextIndopak;
  final String translation;
  final String positionLabel;

  const ShareCardVerseData({
    required this.surahName,
    required this.surahNameArabic,
    required this.surahNumber,
    required this.verseLabel,
    required this.arabicText,
    this.arabicTextIndopak = '',
    required this.translation,
    required this.positionLabel,
    required super.dateLabel,
  });

  @override
  String get sourceLabel => 'QS. $surahName · $surahNumber:$verseLabel';

  @override
  String get shareText => [
    if (arabicText.isNotEmpty) '﴿ $arabicText ﴾',
    sourceLabel,
    if (translation.isNotEmpty) translation,
    kShareCardFooter,
  ].join('\n\n');

  /// Salinan dengan teks Arab yang sudah dipilih untuk font aktif.
  ShareCardVerseData withArabicText(String arabic) => ShareCardVerseData(
    surahName: surahName,
    surahNameArabic: surahNameArabic,
    surahNumber: surahNumber,
    verseLabel: verseLabel,
    arabicText: arabic,
    arabicTextIndopak: arabicTextIndopak,
    translation: translation,
    positionLabel: positionLabel,
    dateLabel: dateLabel,
  );

  factory ShareCardVerseData.fromVerse({
    required String surahName,
    required String surahNameArabic,
    required String surahNumber,
    required String verseLabel,
    required String arabicText,
    String arabicTextIndopak = '',
    required String translation,
    required String positionLabel,
  }) {
    return ShareCardVerseData(
      surahName: surahName,
      surahNameArabic: surahNameArabic,
      surahNumber: surahNumber,
      verseLabel: verseLabel,
      arabicText: arabicText,
      arabicTextIndopak: arabicTextIndopak,
      translation: translation,
      positionLabel: positionLabel,
      dateLabel: shareCardTodayLabel(),
    );
  }
}
