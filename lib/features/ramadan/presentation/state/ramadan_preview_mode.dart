import 'package:flutter/foundation.dart';

/// State pratinjau tema Ramadan dalam memori (`false` secara bawaan).
///
/// Saat bernilai `true`, pembungkus [MaterialApp] menerapkan palet tema Ramadan
/// (terang/gelap mengikuti brightness aktif) ke seluruh layar aplikasi dan
/// menampilkan banner ringkas Mode Ramadan pada Beranda.
///
/// TODO(ramadan-api): Ganti mekanisme pratinjau ini dengan jadwal musim Ramadan
/// otomatis dari konfigurasi server serta preferensi akun.
class RamadanPreviewMode extends ValueNotifier<bool> {
  RamadanPreviewMode._() : super(false);

  static final RamadanPreviewMode instance = RamadanPreviewMode._();

  /// Status aktif pratinjau tema Ramadan.
  bool get isEnabled => value;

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
