import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../storage/secure_storage_service.dart';

class AuthInterceptor extends QueuedInterceptor {
  final SecureStorageService _storageService;
  final Dio _dio;

  AuthInterceptor(this._storageService, this._dio);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['Content-Type'] = 'application/json';
    options.headers['Accept'] = 'application/json';

    // Global client security header per api-contract §0
    const appKey = String.fromEnvironment(
      'APP_KEY',
      defaultValue: 'qurafy_client_dev',
    );
    const appSecret = String.fromEnvironment(
      'APP_SECRET',
      defaultValue: 'secret',
    );
    final basicAuth = base64Encode(utf8.encode('$appKey:$appSecret'));
    options.headers['X-Basic-Auth'] = 'Basic $basicAuth';

    // User bearer token injection
    final isAuthRoute =
        options.path == ApiEndpoints.authGoogle ||
        options.path == ApiEndpoints.authRefresh;
    if (!isAuthRoute) {
      final token = await _storageService.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final isAuthRefresh = err.requestOptions.path == ApiEndpoints.authRefresh;
      if (!isAuthRefresh) {
        final refreshToken = await _storageService.getRefreshToken();
        if (refreshToken != null && refreshToken.isNotEmpty) {
          try {
            final refreshResponse = await _dio.post(
              ApiEndpoints.authRefresh,
              data: {'refreshToken': refreshToken},
              options: Options(headers: {'Authorization': null}),
            );

            if (refreshResponse.statusCode == 200 &&
                refreshResponse.data != null) {
              final data = refreshResponse.data['data'] as Map<String, dynamic>;
              final newAccessToken = data['accessToken'] as String;
              final newRefreshToken = data['refreshToken'] as String;
              final expiresIn = data['expiresIn'] as int?;

              await _storageService.saveTokens(
                accessToken: newAccessToken,
                refreshToken: newRefreshToken,
                expiresIn: expiresIn,
              );

              // Retry original request with new token
              final requestOptions = err.requestOptions;
              requestOptions.headers['Authorization'] =
                  'Bearer $newAccessToken';

              final retryResponse = await _dio.fetch(requestOptions);
              return handler.resolve(retryResponse);
            }
          } catch (_) {
            await _storageService.clearTokens();
          }
        } else {
          await _storageService.clearTokens();
        }
      }
    }

    handler.next(err);
  }
}
