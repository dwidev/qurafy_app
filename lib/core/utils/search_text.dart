/// Pencocokan teks longgar untuk kolom pencarian lintas fitur.
///
/// Pencarian bawaan `String.contains` terlalu kaku: pengguna mengetik
/// `al fatiha` atau `alfatiha` tetapi data tertulis `Al-Fatihah`, dan tak ada
/// yang cocok. Di sini perbandingan dilakukan setelah teks **dinormalisasi** —
/// huruf kecil semua dan seluruh non-alfanumerik dibuang — sehingga tanda
/// hubung, spasi, tanda baca, dan besar-kecil huruf tak lagi jadi penghalang.
///
/// Murni fungsi stateless: tak bergantung pada widget, Cubit, atau entitas.
library;

/// Menormalkan teks untuk pencarian: huruf kecil + hanya huruf/angka.
///
/// `Al-Fatihah` → `alfatihah`; `Ali 'Imran` → `aliimran`.
String normalizeForSearch(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    // Sisakan hanya a-z dan 0-9 (ASCII); cukup untuk nama surah & pengguna.
    if (RegExp(r'[a-z0-9]').hasMatch(char)) buffer.write(char);
  }
  return buffer.toString();
}

/// Apakah [haystack] cocok dengan [query] secara longgar.
///
/// Keduanya dinormalisasi lebih dulu. Query kosong selalu cocok. Pencocokan
/// berlaku untuk sebagian kata (contains) pada tiap kata di [haystack].
bool matchesQuery(String haystack, String query) {
  final q = normalizeForSearch(query);
  if (q.isEmpty) return true;
  return normalizeForSearch(haystack).contains(q);
}
