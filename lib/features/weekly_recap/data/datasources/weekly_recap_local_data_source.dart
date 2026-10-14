import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';

@lazySingleton
class WeeklyRecapLocalDataSource {
  final SharedPreferences _prefs;

  const WeeklyRecapLocalDataSource(this._prefs);

  static String _key(String weekStart) =>
      '${StorageKeys.weeklyRecapDismissed}_$weekStart';

  Future<bool> isDismissed(String weekStart) async {
    return _prefs.getBool(_key(weekStart)) ?? false;
  }

  Future<void> markDismissed(String weekStart) async {
    await _prefs.setBool(_key(weekStart), true);
  }

  Future<void> clear() async {
    final keys = _prefs.getKeys().where(
      (k) => k.startsWith(StorageKeys.weeklyRecapDismissed),
    );
    for (final k in keys) {
      await _prefs.remove(k);
    }
  }
}
