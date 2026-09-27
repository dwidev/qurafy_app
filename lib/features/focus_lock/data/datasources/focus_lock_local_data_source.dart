import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../models/focus_lock_config_model.dart';

/// Penyimpanan pilihan aplikasi yang dikunci.
///
/// Isi storage murni opaque bagi Dart: hanya model yang tahu bentuk JSON-nya,
/// dan `selectionBlob` tidak pernah di-decode.
@lazySingleton
class FocusLockLocalDataSource {
  final SharedPreferences _prefs;

  const FocusLockLocalDataSource(this._prefs);

  Future<FocusLockConfigModel?> load() async {
    final raw = _prefs.getString(StorageKeys.focusLockConfig);
    if (raw == null) return null;

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return FocusLockConfigModel.fromJson(json);
    } catch (_) {
      // Data rusak atau schema lama tidak bisa dipakai. Perlakukan seperti
      // belum pernah memilih, biar user memilih ulang.
      return null;
    }
  }

  Future<void> save(FocusLockConfigModel model) async {
    await _prefs.setString(
      StorageKeys.focusLockConfig,
      jsonEncode(model.toJson()),
    );
  }

  Future<void> clear() async {
    await _prefs.remove(StorageKeys.focusLockConfig);
  }
}
