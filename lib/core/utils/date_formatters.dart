/// Formatter tanggal yang dipakai bersama lintas fitur.
///
/// Berkas ini sengaja berada di `core/utils` supaya fitur mana pun bisa
/// memakainya tanpa saling mengimpor antar-feature. Isinya murni fungsi
/// stateless: tak bergantung pada Cubit, widget, atau entitas mana pun.
library;

const List<String> indoMonthShortNames = [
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

/// Nama bulan Indonesia versi pendek dari [month] (1–12).
String indoMonthShort(int month) =>
    indoMonthShortNames[(month - 1).clamp(0, 11)];

const List<String> indoMonthNames = [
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

/// Nama bulan Indonesia versi panjang dari [month] (1–12).
String indoMonthName(int month) => indoMonthNames[(month - 1).clamp(0, 11)];

const List<String> indoDayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Nama hari Indonesia dari [weekday] (1 = Senin … 7 = Minggu, sesuai
/// [DateTime.weekday]).
String indoDayName(int weekday) =>
    indoDayNames[(weekday - 1).clamp(0, 6)];

/// `6 Sep 2026`
String formatShortDate(DateTime dt) =>
    '${dt.day} ${indoMonthShort(dt.month)} ${dt.year}';

/// Selisih hari `dt` dari hari ini dalam bahasa manusia:
/// `Hari ini`, `Kemarin`, `Besok`, atau `N hari lalu`/`N hari lagi`.
///
/// Selalu dibandingkan pada batas hari (bukan jam), jadi hasilnya stabil
/// sepanjang hari. Dipakai daftar bacaan analitik agar rentang ayat punya rasa
/// waktu tanpa tanggal penuh yang berat.
String formatRelativeDay(DateTime dt, {DateTime? now}) {
  final base = now ?? DateTime.now();
  final a = DateTime(dt.year, dt.month, dt.day);
  final b = DateTime(base.year, base.month, base.day);
  final diff = a.difference(b).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == -1) return 'Kemarin';
  if (diff == 1) return 'Besok';
  if (diff < 0) return '${-diff} hari lalu';
  return '$diff hari lagi';
}
