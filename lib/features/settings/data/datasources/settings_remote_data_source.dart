import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/user_settings_model.dart';

abstract class SettingsRemoteDataSource {
  Future<UserSettingsModel> getSettings();
  Future<void> updateSettings(UserSettingsModel settings);
}

@LazySingleton(as: SettingsRemoteDataSource)
class SettingsRemoteDataSourceImpl implements SettingsRemoteDataSource {
  final DioClient _client;

  const SettingsRemoteDataSourceImpl(this._client);

  @override
  Future<UserSettingsModel> getSettings() async {
    final response = await _client.get(ApiEndpoints.userSettings);
    final raw = response.data as Map<String, dynamic>;
    return UserSettingsModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<void> updateSettings(UserSettingsModel settings) async {
    await _client.patch(ApiEndpoints.userSettings, data: settings.toJson());
  }
}
