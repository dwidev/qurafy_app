import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/constants/storage_keys.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/features/media_player/data/repositories/media_settings_repository_impl.dart';
import 'package:qurafy_app/features/media_player/domain/entities/media_settings.dart';
import 'package:qurafy_app/features/media_player/domain/entities/player_repeat_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MediaSettingsRepositoryImpl repository;

  Future<void> boot(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    repository = MediaSettingsRepositoryImpl(QurafyPreferenceStore(prefs));
  }

  setUp(() => boot({}));

  test('memakai bawaan saat preferensi belum pernah disimpan', () {
    expect(repository.readSettings(), const MediaSettings());
  });

  test('menyimpan dan membaca ulang satu JSON lengkap', () async {
    await repository.saveSettings(
      const MediaSettings(
        repeatMode: PlayerRepeatMode.one,
        speed: 1.5,
        autoNext: false,
        backgroundAudioEnabled: true,
      ),
    );
    await repository.saveVolumes(quranVolume: 0.4, ambientVolume: 0.8);

    expect(
      repository.readSettings(),
      const MediaSettings(
        repeatMode: PlayerRepeatMode.one,
        speed: 1.5,
        autoNext: false,
        backgroundAudioEnabled: true,
        quranVolume: 0.4,
        ambientVolume: 0.8,
      ),
    );
  });

  test('menyimpan settings tidak menimpa volume yang sudah ada', () async {
    await repository.saveVolumes(quranVolume: 0.3, ambientVolume: 0.7);
    await repository.saveSettings(
      const MediaSettings(speed: 2.0, autoNext: false),
    );

    final settings = repository.readSettings();
    expect(settings.speed, 2.0);
    expect(settings.autoNext, false);
    expect(settings.quranVolume, 0.3);
    expect(settings.ambientVolume, 0.7);
  });

  test('JSON rusak atau field tidak dikenal jatuh ke bawaan', () async {
    await boot({StorageKeys.mediaSettings: '{bukan json'});
    expect(repository.readSettings(), const MediaSettings());

    await boot({
      StorageKeys.mediaSettings: jsonEncode({
        'repeatMode': 'hilang',
        'speed': 3.0,
        'autoNext': 'bukan bool',
        'quranVolume': 4.2,
        'ambientVolume': -1.0,
      }),
    });

    final settings = repository.readSettings();
    expect(settings.repeatMode, PlayerRepeatMode.all);
    expect(settings.speed, MediaSettings.defaultSpeed);
    expect(settings.autoNext, true);
    expect(settings.quranVolume, 1.0);
    expect(settings.ambientVolume, 0.0);
  });

  test('volume di luar rentang dijepit sebelum ditulis', () async {
    await repository.saveVolumes(quranVolume: 5.0, ambientVolume: -2.0);

    expect(repository.readSettings().quranVolume, 1.0);
    expect(repository.readSettings().ambientVolume, 0.0);
  });
}
