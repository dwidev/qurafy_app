import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../constants/app_env.dart';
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

    // Compile-time client authentication header per api-contract §0
    final basicAuth = base64Encode(
      utf8.encode('${AppEnv.appKey}:${AppEnv.appSecret}'),
    );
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
              final raw = refreshResponse.data;
              final data =
                  (raw is Map<String, dynamic> &&
                      raw['data'] is Map<String, dynamic>)
                  ? raw['data'] as Map<String, dynamic>
                  : (raw is Map<String, dynamic> ? raw : <String, dynamic>{});

              final newAccessToken = data['accessToken'] as String?;
              final newRefreshToken =
                  data['refreshToken'] as String? ?? refreshToken;
              final expiresIn = data['expiresIn'] as int?;

              if (newAccessToken != null && newAccessToken.isNotEmpty) {
                await _storageService.saveTokens(
                  accessToken: newAccessToken,
                  refreshToken: newRefreshToken,
                  expiresIn: expiresIn,
                );

                final requestOptions = err.requestOptions;
                requestOptions.headers['Authorization'] =
                    'Bearer $newAccessToken';

                final retryResponse = await _dio.fetch(requestOptions);
                return handler.resolve(retryResponse);
              }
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
