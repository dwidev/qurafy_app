import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../constants/api_endpoints.dart';
import '../di/injection.dart';
import '../localization/locale_cubit.dart';
import '../monitoring/alice_service.dart';
import '../session/session_expiry_notifier.dart';
import '../storage/secure_storage_service.dart';
import 'auth_interceptor.dart';
import 'basic_auth_interceptor.dart';
import 'dio_exception_extensions.dart';
import 'error_interceptor.dart';
import 'language_interceptor.dart';
import 'timezone_interceptor.dart';

@lazySingleton
class DioClient {
  final Dio _dio;
  final SecureStorageService _storageService;
  final AliceService _aliceService;
  final SessionExpiryNotifier _sessionExpiry;

  /// [sessionExpiry] dioper lewat constructor, bukan diambil dari GetIt di
  /// dalam sini: pembuatan DioClient terjadi saat container masih menyusun
  /// dependensi, dan lookup implisit saat itu bisa gagal kalau urutannya
  /// berubah.
  DioClient(
    this._dio,
    this._storageService,
    this._aliceService,
    this._sessionExpiry,
  ) {
    _dio.options = BaseOptions(
      baseUrl: ApiEndpoints.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      responseType: ResponseType.json,
    );

    // 1. Header & Auth Interceptors (menambahkan X-Basic-Auth, X-Timezone,
    //    Accept-Language, Authorization)
    _dio.interceptors.addAll([
      BasicAuthInterceptor(),
      TimezoneInterceptor(),
      LanguageInterceptor(() => getIt<LocaleCubit>().state),
      AuthInterceptor(_storageService, _aliceService, null, _sessionExpiry),
    ]);

    // 2. Alice Interceptor (diletakkan setelah header interceptors agar mencatat semua headers lengkap)
    _aliceService.addInterceptor(dio: _dio);

    // 3. Error Interceptor (mapping DioException ke domain Exception)
    _dio.interceptors.add(ErrorInterceptor());
  }

  Dio get dio => _dio;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _safeCall(
      call: () {
        return _dio.get<T>(
          path,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        );
      },
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _safeCall(
      call: () {
        return _dio.post<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        );
      },
    );
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _safeCall(
      call: () {
        return _dio.patch<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        );
      },
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _safeCall(
      call: () {
        return _dio.put<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        );
      },
    );
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _safeCall(
      call: () {
        return _dio.delete<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        );
      },
    );
  }

  Future<Response<T>> _safeCall<T>({
    required Future<Response<T>> Function() call,
  }) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw e.toDomainException();
    }
  }
}
