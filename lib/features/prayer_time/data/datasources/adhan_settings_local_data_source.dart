import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../domain/entities/adhan_settings.dart';
import '../models/adhan_settings_model.dart';

/// Sumber data preferensi suara sholat di perangkat.
@lazySingleton
class AdhanSettingsLocalDataSource {
  final SharedPreferences _prefs;

  const AdhanSettingsLocalDataSource(this._prefs);

  Future<AdhanSettings> read() async {
    final raw = _prefs.getString(StorageKeys.adhanSettings);
    if (raw == null || raw.isEmpty) return const AdhanSettings();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const AdhanSettings();
      return AdhanSettingsModel.fromJson(decoded);
    } catch (error) {
      debugPrint('[AdhanSettings] read failed, pakai bawaan: $error');
      return const AdhanSettings();
    }
  }

  Future<void> write(AdhanSettings settings) async {
    final model = AdhanSettingsModel.fromEntity(settings);
    await _prefs.setString(
      StorageKeys.adhanSettings,
      jsonEncode(model.toJson()),
    );
  }
}
