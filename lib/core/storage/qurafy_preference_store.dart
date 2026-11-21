import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pintu tunggal untuk preferensi perangkat yang tidak sensitif.
///
/// Isinya hanya pengaturan UI/pemutaran (boolean, angka, nama enum). Token,
/// kredensial, dan data pribadi tetap di `SecureStorageService`. Membaca
/// memakai salinan in-memory dari [SharedPreferences], jadi aman dipanggil di
/// constructor cubit tanpa menunggu disk.
@lazySingleton
class QurafyPreferenceStore {
  final SharedPreferences _prefs;

  const QurafyPreferenceStore(this._prefs);

  /// Nilai untuk [key], atau `null` bila kosong atau tipenya tidak cocok.
  ///
  /// Pemeriksaan tipe mencegah nilai lama hasil versi app sebelumnya merusak
  /// pemanggil saat model berubah.
  T? read<T>(String key) {
    final value = _prefs.get(key);
    return value is T ? value : null;
  }

  /// Simpan [value] untuk [key].
  ///
  /// `SharedPreferences` memperbarui memori langsung dan menulis disk di
  /// belakang, jadi pemanggil UI cukup membungkusnya dengan `unawaited`.
  Future<void> write<T>(String key, T value) {
    return switch (value) {
      bool v => _prefs.setBool(key, v),
      double v => _prefs.setDouble(key, v),
      int v => _prefs.setInt(key, v),
      String v => _prefs.setString(key, v),
      List<String> v => _prefs.setStringList(key, v),
      _ => throw ArgumentError.value(value, 'value', 'Tipe tidak didukung'),
    };
  }

  Future<void> remove(String key) => _prefs.remove(key);
}
