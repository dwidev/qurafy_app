import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';

/// Menyimpan apakah pengguna sudah melewati onboarding izin lokasi.
///
/// Flag ini murni penanda lokal: bernilai `true` setelah pengguna menekan
/// "Izinkan Akses Lokasi" (atau memilih "Nanti saja"), sehingga halaman izin
/// tidak muncul lagi pada pembukaan berikutnya.
@lazySingleton
class LocationOnboardingLocalDataSource {
  final SharedPreferences _prefs;

  const LocationOnboardingLocalDataSource(this._prefs);

  Future<bool> isDone() async =>
      _prefs.getBool(StorageKeys.locationOnboardingDone) ?? false;

  Future<void> markDone() async {
    await _prefs.setBool(StorageKeys.locationOnboardingDone, true);
  }
}
