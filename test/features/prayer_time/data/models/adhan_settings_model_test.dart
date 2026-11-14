import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/prayer_time/data/models/adhan_settings_model.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/adhan_settings.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';

void main() {
  group('AdhanSettingsModel', () {
    test('round-trip JSON mempertahankan nilai', () {
      const settings = AdhanSettings(
        enabled: false,
        mode: PrayerSoundMode.vibrateOnly,
        activePrayers: {PrayerType.subuh, PrayerType.isya},
        playFullAdhanInApp: false,
      );

      final restored = AdhanSettingsModel.fromJson(
        jsonDecode(jsonEncode(AdhanSettingsModel.fromEntity(settings).toJson()))
            as Map<String, dynamic>,
      );

      expect(restored.enabled, isFalse);
      expect(restored.mode, PrayerSoundMode.vibrateOnly);
      expect(restored.activePrayers, {PrayerType.subuh, PrayerType.isya});
      expect(restored.playFullAdhanInApp, isFalse);
    });

    test('JSON kosong memakai bawaan mati dengan lima waktu', () {
      final settings = AdhanSettingsModel.fromJson(const {});

      expect(settings.enabled, isFalse);
      expect(settings.mode, PrayerSoundMode.adhan);
      expect(settings.activePrayers, AdhanSettings.fivePrayers);
      expect(settings.playFullAdhanInApp, isTrue);
    });

    test('mode tak dikenal jatuh ke adzan', () {
      final settings = AdhanSettingsModel.fromJson(const {'mode': 'ngawur'});

      expect(settings.mode, PrayerSoundMode.adhan);
    });

    test('daftar waktu rusak atau kosong kembali ke lima waktu', () {
      final corrupted = AdhanSettingsModel.fromJson(const {
        'activePrayers': ['terbit', 'ngawur'],
      });
      final empty = AdhanSettingsModel.fromJson(const {
        'activePrayers': <String>[],
      });

      expect(corrupted.activePrayers, AdhanSettings.fivePrayers);
      expect(empty.activePrayers, AdhanSettings.fivePrayers);
    });
  });
}
