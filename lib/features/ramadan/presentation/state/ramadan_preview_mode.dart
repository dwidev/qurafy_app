import 'package:flutter/foundation.dart';

/// State pratinjau tema Ramadan dalam memori (`false` secara bawaan).
///
/// Saat bernilai `true`, pembungkus [MaterialApp] menerapkan palet tema Ramadan
/// (terang/gelap mengikuti brightness aktif) ke seluruh layar aplikasi dan
/// menampilkan konteks Ramadan terintegrasi pada Khatam Planner serta tombol
/// mengambang di Beranda.
///
/// TODO(ramadan-api): Ganti mekanisme pratinjau ini dengan jadwal musim Ramadan
/// otomatis dari konfigurasi server serta preferensi akun.
class RamadanPreviewMode extends ValueNotifier<bool> {
  RamadanPreviewMode._() : super(false);

  static final RamadanPreviewMode instance = RamadanPreviewMode._();

  static final DateTime _ramadan1448Start = DateTime(2027, 2, 8);
  static final DateTime _ramadan1448End = DateTime(2027, 3, 10);

  /// Status aktif pratinjau tema Ramadan.
  bool get isEnabled => value;

  /// Mengembalikan `true` bila tanggal kalender [now] masuk dalam perkiraan
  /// jendela Ramadan 1448 H (8 Feb 2027 – 10 Mar 2027, inklusif).
  ///
  /// TODO(ramadan-api): Ganti jendela perkiraan ini dengan jadwal musim Ramadan
  /// resmi dari konfigurasi server.
  static bool isRamadanSeason(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    return !day.isBefore(_ramadan1448Start) && !day.isAfter(_ramadan1448End);
  }

  /// Menentukan apakah entri Mode Ramadan di Beranda tampil pada waktu [now].
  bool isHomeEntryVisibleAt(DateTime now) => isEnabled || isRamadanSeason(now);

  /// Menentukan apakah entri Mode Ramadan di Beranda tampil pada waktu sekarang.
  bool get isHomeEntryVisible => isHomeEntryVisibleAt(DateTime.now());

  /// Mengatur status aktif pratinjau tema Ramadan.
  void setEnabled(bool enabled) {
    if (value == enabled) return;
    value = enabled;
  }

  /// Membalik status aktif pratinjau tema Ramadan.
  void toggle() => setEnabled(!value);

  /// Mengembalikan status pratinjau ke bawaan (`false`), khusus untuk pengujian.
  void reset() {
    value = false;
  }
}
