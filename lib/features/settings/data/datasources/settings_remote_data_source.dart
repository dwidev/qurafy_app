import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error/exceptions.dart';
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
    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final payload = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;
      return UserSettingsModel.fromJson(payload);
    }
    throw const ServerException(message: 'Format pengaturan tidak valid.');
  }

  @override
  Future<void> updateSettings(UserSettingsModel settings) async {
    await _client.patch(ApiEndpoints.userSettings, data: settings.toJson());
  }
}
