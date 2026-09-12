import 'dart:convert';

import 'package:dio/dio.dart';

import '../../features/auth/data/models/auth_token_model.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_env.dart';
import '../storage/secure_storage_service.dart';

class AuthInterceptor extends QueuedInterceptor {
  final SecureStorageService _storageService;
  final Dio _tokenDio;

  AuthInterceptor(this._storageService, [Dio? tokenDio])
    : _tokenDio =
          tokenDio ??
          Dio(
            BaseOptions(
              baseUrl: ApiEndpoints.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
              sendTimeout: const Duration(seconds: 15),
              responseType: ResponseType.json,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'X-Basic-Auth':
                    'Basic ${base64Encode(utf8.encode('${AppEnv.appKey}:${AppEnv.appSecret}'))}',
              },
            ),
          );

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
            final refreshResponse = await _tokenDio.post(
              ApiEndpoints.authRefresh,
              data: {'refreshToken': refreshToken},
            );

            if (refreshResponse.statusCode == 200 &&
                refreshResponse.data != null) {
              final raw = refreshResponse.data;
              final Map<String, dynamic> payload = (raw is Map<String, dynamic>)
                  ? raw
                  : <String, dynamic>{};

              final tokenModel = AuthTokenModel.fromJson(payload);

              if (tokenModel.accessToken.isNotEmpty) {
                await _storageService.saveTokens(
                  accessToken: tokenModel.accessToken,
                  refreshToken: tokenModel.refreshToken.isNotEmpty
                      ? tokenModel.refreshToken
                      : refreshToken,
                  expiresIn: tokenModel.expiresIn,
                );

                final requestOptions = err.requestOptions;
                requestOptions.headers['Authorization'] =
                    'Bearer ${tokenModel.accessToken}';

                final retryResponse = await _tokenDio.fetch(requestOptions);
                return handler.resolve(retryResponse);
              }
            }
          } catch (_) {
            await _storageService.clearTokens();
            return handler.next(err);
          }
        } else {
          await _storageService.clearTokens();
          return handler.next(err);
        }
      }
    }

    return handler.next(err);
  }
}
