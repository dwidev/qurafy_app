import '../entities/media_settings.dart';

/// Preferensi pemutar murottal yang disimpan di perangkat.
///
/// Volume punya method sendiri karena pemiliknya `MediaPlaybackCubit`,
/// sedangkan field lain milik `MediaSettingsCubit`. Implementasi menggabungkan
/// dengan nilai tersimpan agar satu penulisan tidak menghapus bagian lain.
abstract class MediaSettingsRepository {
  MediaSettings readSettings();

  Future<void> saveSettings(MediaSettings settings);
  Future<void> saveVolumes({
    required double quranVolume,
    required double ambientVolume,
  });
}
