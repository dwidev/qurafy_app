import 'package:dio/dio.dart';

import '../../features/auth/data/models/auth_token_model.dart';
import '../constants/api_endpoints.dart';
import '../monitoring/alice_service.dart';
import '../storage/secure_storage_service.dart';
import 'basic_auth_interceptor.dart';
import 'timezone_interceptor.dart';

class AuthInterceptor extends QueuedInterceptor {
  final SecureStorageService _storageService;
  final Dio _tokenDio;

  AuthInterceptor(
    this._storageService,
    AliceService aliceService, [
    Dio? tokenDio,
  ]) : _tokenDio = tokenDio ?? _buildDio(aliceService);

  static Dio _buildDio(AliceService aliceService) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        responseType: ResponseType.json,
      ),
    );
    dio.interceptors.addAll([BasicAuthInterceptor(), TimezoneInterceptor()]);
    aliceService.addInterceptor(dio: dio);
    return dio;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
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
