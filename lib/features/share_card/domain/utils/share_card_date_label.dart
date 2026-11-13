const List<String> _indonesianMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Tanggal hari ini dalam format "12 November 2026" untuk label kartu.
String shareCardTodayLabel() {
  final now = DateTime.now();
  return '${now.day} ${_indonesianMonths[now.month - 1]} ${now.year}';
}
