import 'package:injectable/injectable.dart';

import '../../domain/entities/adhan_settings.dart';
import '../../domain/repositories/adhan_settings_repository.dart';
import '../datasources/adhan_settings_local_data_source.dart';

@LazySingleton(as: AdhanSettingsRepository)
class AdhanSettingsRepositoryImpl implements AdhanSettingsRepository {
  final AdhanSettingsLocalDataSource _localDataSource;

  const AdhanSettingsRepositoryImpl(this._localDataSource);

  @override
  Future<AdhanSettings> getSettings() => _localDataSource.read();

  @override
  Future<void> saveSettings(AdhanSettings settings) =>
      _localDataSource.write(settings);
}
