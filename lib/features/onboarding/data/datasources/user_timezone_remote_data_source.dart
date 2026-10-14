import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/user_timezone_model.dart';

abstract class UserTimezoneRemoteDataSource {
  Future<UserTimezoneModel> getTimezone();
  Future<UserTimezoneModel> updateTimezone(String timezone);
}

@LazySingleton(as: UserTimezoneRemoteDataSource)
class UserTimezoneRemoteDataSourceImpl implements UserTimezoneRemoteDataSource {
  final DioClient _client;

  const UserTimezoneRemoteDataSourceImpl(this._client);

  @override
  Future<UserTimezoneModel> getTimezone() async {
    final response = await _client.get(ApiEndpoints.userTimezone);
    return _parse(response.data);
  }

  @override
  Future<UserTimezoneModel> updateTimezone(String timezone) async {
    final response = await _client.put(
      ApiEndpoints.userTimezone,
      data: {'timezone': timezone},
    );
    return _parse(response.data);
  }

  UserTimezoneModel _parse(Object? body) {
    final raw = body as Map<String, dynamic>;
    return UserTimezoneModel.fromJson(raw['data'] as Map<String, dynamic>);
  }
}
