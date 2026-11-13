import '../entities/share_card_data.dart';

/// Font ayat yang bisa dipilih di layar kartu bagikan.
///
/// `key` sama dengan kunci preferensi font di settings, jadi gaya yang dipakai
/// kartu konsisten dengan reader. Teks Arab yang dipasok ke kartu juga mengikuti
/// font: IndoPak memakai varian teksnya sendiri (punya penanda waqf PUA),
/// sementara tiga font lain memakai teks imlaei yang aman untuk semuanya.
enum ShareCardFont {
  uthmanic('Uthmani', 'uthmanic'),
  amiri('Amiri', 'amiri'),
  scheherazade('Scheherazade', 'scheherazade'),
  indopak('IndoPak', 'indopak');

  final String label;
  final String key;

  const ShareCardFont(this.label, this.key);
}

extension ShareCardFontText on ShareCardFont {
  /// Teks Arab yang cocok untuk font ini. IndoPak memakai varian teksnya sendiri
  /// supaya penanda waqf tidak tampil sebagai kotak/glif aneh di font lain.
  String arabicTextFor(ShareCardVerseData data) =>
      this == ShareCardFont.indopak && data.arabicTextIndopak.isNotEmpty
      ? data.arabicTextIndopak
      : data.arabicText;
}
