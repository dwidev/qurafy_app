import 'package:intl/intl.dart';

/// Tanggal hari ini dalam format "12 November 2026" untuk label kartu.
///
/// Nama bulan mengikuti `Intl.defaultLocale`, yang disinkronkan dengan bahasa
/// aplikasi oleh `LocaleCubit`.
String shareCardTodayLabel() {
  return DateFormat('d MMMM yyyy').format(DateTime.now());
}
