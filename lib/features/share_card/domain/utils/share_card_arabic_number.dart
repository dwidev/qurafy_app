/// Angka Latin → angka Arab-Indic (٠١٢٣٤٥٦٧٨٩) untuk ornamen kartu bagikan.
///
/// Hanya digit yang diganti; titik dua, en dash, dan pemisah lain dibiarkan
/// agar label nomor ayat tetap terbaca sebagai nomor.
const List<String> _arabicDigits = [
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

/// Ubah seluruh digit pada [label] ke angka Arab-Indic.
String shareCardArabicNumberLabel(String label) {
  return label.replaceAllMapped(
    RegExp(r'\d'),
    (match) => _arabicDigits[int.parse(match[0]!)],
  );
}
