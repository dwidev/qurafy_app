import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';

/// Simpanan harga emas terakhir, dipakai saat jaringan gagal.
@lazySingleton
class GoldPriceLocalDataSource {
  final SharedPreferences _prefs;

  const GoldPriceLocalDataSource(this._prefs);

  double? readIdrPerOunce() =>
      _prefs.getDouble(StorageKeys.goldPriceIdrPerOunce);

  DateTime? readSavedAt() {
    final millis = _prefs.getInt(StorageKeys.goldPriceSavedAt);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> save(double idrPerOunce, DateTime savedAt) async {
    await _prefs.setDouble(StorageKeys.goldPriceIdrPerOunce, idrPerOunce);
    await _prefs.setInt(
      StorageKeys.goldPriceSavedAt,
      savedAt.millisecondsSinceEpoch,
    );
  }
}
