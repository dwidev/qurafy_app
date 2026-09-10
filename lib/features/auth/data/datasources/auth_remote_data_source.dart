import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/auth_token_model.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<({AuthTokenModel token, UserModel user})> signInWithGoogle(
    String idToken,
  );
  Future<AuthTokenModel> refreshToken(String refreshToken);
  Future<void> logout(String refreshToken);
}

@LazySingleton(as: AuthRemoteDataSource)
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final DioClient _client;

  const AuthRemoteDataSourceImpl(this._client);

  @override
  Future<({AuthTokenModel token, UserModel user})> signInWithGoogle(
    String idToken,
  ) async {
    final response = await _client.post(
      ApiEndpoints.authGoogle,
      data: {'idToken': idToken},
    );

    final rawData = response.data;
    if (rawData is Map<String, dynamic> &&
        rawData['data'] is Map<String, dynamic>) {
      final payload = rawData['data'] as Map<String, dynamic>;
      final token = AuthTokenModel.fromJson(payload);
      final user = UserModel.fromJson(
        payload['user'] as Map<String, dynamic>? ?? {},
      );
      return (token: token, user: user);
    }

    throw const ServerException(
      message: 'Invalid authentication response structure.',
    );
  }

  @override
  Future<AuthTokenModel> refreshToken(String refreshToken) async {
    final response = await _client.post(
      ApiEndpoints.authRefresh,
      data: {'refreshToken': refreshToken},
    );

    final rawData = response.data;
    if (rawData is Map<String, dynamic> &&
        rawData['data'] is Map<String, dynamic>) {
      return AuthTokenModel.fromJson(rawData['data'] as Map<String, dynamic>);
    }

    throw const ServerException(
      message: 'Failed to refresh authentication token.',
    );
  }

  @override
  Future<void> logout(String refreshToken) async {
    await _client.post(
      ApiEndpoints.authLogout,
      data: {'refreshToken': refreshToken},
    );
  }
}
