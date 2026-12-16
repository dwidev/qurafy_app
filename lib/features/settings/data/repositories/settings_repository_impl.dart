import 'package:injectable/injectable.dart';

import '../../domain/entities/user_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_remote_data_source.dart';
import '../models/user_settings_model.dart';

@LazySingleton(as: SettingsRepository)
class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsRemoteDataSource _remoteDataSource;

  const SettingsRepositoryImpl(this._remoteDataSource);

  @override
  Future<UserSettings> getSettings() {
    return _remoteDataSource.getSettings();
  }

  @override
  Future<void> updateSettings(UserSettings settings) {
    final model = UserSettingsModel(
      userId: settings.userId,
      theme: settings.theme,
      readerMode: settings.readerMode,
      arabicFontFamily: settings.arabicFontFamily,
      arabicFontSize: settings.arabicFontSize,
      recitationId: settings.recitationId,
      showTranslation: settings.showTranslation,
      showTransliteration: settings.showTransliteration,
      showTajweed: settings.showTajweed,
      mushafTheme: settings.mushafTheme,
      language: settings.language,
      gender: settings.gender,
      dailyTargetMinutes: settings.dailyTargetMinutes,
      haidEnabled: settings.haidEnabled,
      haidQuranNotice: settings.haidQuranNotice,
      periodLengthDays: settings.periodLengthDays,
      profileOnboardingCompleted: settings.profileOnboardingCompleted,
    );
    return _remoteDataSource.updateSettings(model);
  }
}
