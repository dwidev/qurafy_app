import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/storage/qurafy_preference_store.dart';
import '../../domain/entities/media_settings.dart';
import '../../domain/repositories/media_settings_repository.dart';
import '../models/media_settings_model.dart';

/// Menyimpan preferensi pemutar sebagai satu JSON lewat [QurafyPreferenceStore].
///
/// Penulisan parsial membaca nilai tersimpan lebih dulu lalu menggabungkannya,
/// jadi perubahan kecepatan tidak menimpa volume yang baru diubah.
@LazySingleton(as: MediaSettingsRepository)
class MediaSettingsRepositoryImpl implements MediaSettingsRepository {
  final QurafyPreferenceStore _store;

  const MediaSettingsRepositoryImpl(this._store);

  @override
  MediaSettings readSettings() {
    final raw = _store.read<String>(StorageKeys.mediaSettings);
    if (raw == null || raw.isEmpty) return const MediaSettings();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const MediaSettings();
      return MediaSettingsModel.fromJson(decoded);
    } catch (error) {
      debugPrint('[MediaSettings] read failed, pakai bawaan: $error');
      return const MediaSettings();
    }
  }

  @override
  Future<void> saveSettings(MediaSettings settings) {
    final current = readSettings();
    return _write(
      settings.copyWith(
        quranVolume: current.quranVolume,
        ambientVolume: current.ambientVolume,
      ),
    );
  }

  @override
  Future<void> saveVolumes({
    required double quranVolume,
    required double ambientVolume,
  }) {
    final current = readSettings();
    return _write(
      current.copyWith(
        quranVolume: quranVolume.clamp(0.0, 1.0).toDouble(),
        ambientVolume: ambientVolume.clamp(0.0, 1.0).toDouble(),
      ),
    );
  }

  Future<void> _write(MediaSettings settings) {
    return _store.write(
      StorageKeys.mediaSettings,
      jsonEncode(MediaSettingsModel.toJson(settings)),
    );
  }
}
