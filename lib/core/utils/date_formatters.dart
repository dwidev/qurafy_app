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

/// `6 Sep 2026`
String formatShortDate(DateTime dt) =>
    '${dt.day} ${indoMonthShort(dt.month)} ${dt.year}';
