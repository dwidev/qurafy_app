import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error/exceptions.dart';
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

    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final payload = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;

      final token = AuthTokenModel.fromJson(payload);
      final user = UserModel.fromJson(
        payload['user'] as Map<String, dynamic>? ?? {},
      );

      return (token: token, user: user);
    }

    throw const ServerException(
      message: 'Format data autentikasi tidak valid.',
    );
  }

  @override
  Future<AuthTokenModel> refreshToken(String refreshToken) async {
    final response = await _client.post(
      ApiEndpoints.authRefresh,
      data: {'refreshToken': refreshToken},
    );

    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final payload = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;

      return AuthTokenModel.fromJson(payload);
    }

    throw const ServerException(
      message: 'Gagal memperbarui token autentikasi.',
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
