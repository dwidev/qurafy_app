import 'dart:async';

import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/features/settings/data/models/user_settings_model.dart';
import 'package:qurafy_app/features/settings/domain/repositories/settings_repository.dart';

/// Preferensi profil hasil onboarding: gender dan target menit harian.
///
/// Disimpan lokal lebih dulu (langsung lanjut tanpa menunggu jaringan), lalu
/// PATCH /settings dikirim di belakang. Bila backend belum mendukung field
/// baru, kegagalan diabaikan dan nilai lokal tetap dipakai.
class OnboardingProfileStore {
  const OnboardingProfileStore._();

  static const String doneKey = 'onboarding_profile_done';
  static const String genderKey = 'profile_gender';
  static const String dailyTargetKey = 'profile_daily_target_minutes';

  static QurafyPreferenceStore? get _prefs =>
      getIt.isRegistered<QurafyPreferenceStore>()
      ? getIt<QurafyPreferenceStore>()
      : null;

  // Tanpa DI (unit test) gate dianggap selesai; di app prefs selalu terdaftar.
  static bool get isDone => _prefs?.read<bool>(doneKey) ?? true;
  static String? get gender => _prefs?.read<String>(genderKey);
  static int get dailyTargetMinutes => _prefs?.read<int>(dailyTargetKey) ?? 20;

  static Future<void> markDone() async {
    await _prefs?.write(doneKey, true);
  }

  static Future<void> save({
    required String? gender,
    required int dailyTargetMinutes,
  }) async {
    await updateLocal(gender: gender, dailyTargetMinutes: dailyTargetMinutes);
    unawaited(_syncSettings(gender: gender, minutes: dailyTargetMinutes));
  }

  /// Menulis profil ke cache lokal saja, tanpa PATCH. Dipakai saat preferensi
  /// datang dari server supaya pembaca lokal (mis. penjadwal salat) ikut segar.
  static Future<void> updateLocal({
    required String? gender,
    required int dailyTargetMinutes,
  }) async {
    final prefs = _prefs;
    await prefs?.write(doneKey, true);
    if (gender == null) {
      await prefs?.remove(genderKey);
    } else {
      await prefs?.write(genderKey, gender);
    }
    await prefs?.write(dailyTargetKey, dailyTargetMinutes);
  }

  static Future<void> _syncSettings({
    required String? gender,
    required int minutes,
  }) async {
    if (!getIt.isRegistered<SettingsRepository>()) return;
    try {
      final repository = getIt<SettingsRepository>();
      final current = await repository.getSettings();
      final model = UserSettingsModel(
        userId: current.userId,
        theme: current.theme,
        readerMode: current.readerMode,
        arabicFontFamily: current.arabicFontFamily,
        arabicFontSize: current.arabicFontSize,
        recitationId: current.recitationId,
        showTranslation: current.showTranslation,
        showTransliteration: current.showTransliteration,
        showTajweed: current.showTajweed,
        mushafTheme: current.mushafTheme,
        language: current.language,
        gender: gender,
        dailyTargetMinutes: minutes,
        haidEnabled: gender == 'female',
        haidQuranNotice: current.haidQuranNotice,
      );
      await repository.updateSettings(model);
    } catch (_) {
      // Backend lama/belum mendukung field ini: preferensi lokal tetap sah.
    }
  }
}
