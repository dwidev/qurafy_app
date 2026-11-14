import '../entities/adhan_settings.dart';

abstract class AdhanSettingsRepository {
  Future<AdhanSettings> getSettings();
  Future<void> saveSettings(AdhanSettings settings);
}
