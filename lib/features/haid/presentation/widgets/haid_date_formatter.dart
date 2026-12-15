import 'package:flutter/widgets.dart';

const List<String> _monthShortId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _monthShortEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _monthFullId = [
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

const List<String> _monthFullEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _weekdaysShortId = [
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

const List<String> _weekdaysShortEn = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

/// Utilitas pemformat tanggal lokal (ID/EN) khusus tampilan tracker haid.
class HaidDateFormatter {
  HaidDateFormatter._();

  static bool _isIndonesian(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'id';

  /// Memformat tanggal ringkas seperti `15 Des` atau `15 Dec`.
  static String dayMonth(BuildContext context, DateTime date) {
    final months = _isIndonesian(context) ? _monthShortId : _monthShortEn;
    return '${date.day} ${months[date.month - 1]}';
  }

  /// Memformat kepala bulan kalender seperti `Desember 2026` atau `December 2026`.
  static String monthYear(BuildContext context, DateTime month) {
    final months = _isIndonesian(context) ? _monthFullId : _monthFullEn;
    return '${months[month.month - 1]} ${month.year}';
  }

  /// Mengembalikan label 7 hari pendek berurutan Senin hingga Minggu.
  static List<String> weekdaysShort(BuildContext context) =>
      _isIndonesian(context) ? _weekdaysShortId : _weekdaysShortEn;
}
