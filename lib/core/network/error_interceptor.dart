import 'package:dio/dio.dart';

import '../errors/crashlytics_reporter.dart';
import '../localization/app_language.dart';
import 'api_error_messages.dart';
import 'error/exceptions.dart';

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response != null) {
      // Laporan dikirim apa adanya (setelah disanitasi) sebelum error diubah
      // menjadi domain exception, karena body dan status hanya ada di sini.
      CrashlyticsReporter.reportHttpError(err);
    }

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return handler.reject(
        err.copyWith(error: const NetworkException(code: 'NETWORK_ERROR')),
      );
    }

    if (err.response != null) {
      final statusCode = err.response?.statusCode;
      final responseData = err.response?.data;

      String? code;

      if (responseData is Map<String, dynamic>) {
        code = responseData['code']?.toString();
      }

      final language = AppLanguage.fromCode(
        err.requestOptions.headers['Accept-Language']?.toString(),
      );
      final message = apiErrorMessage(
        code: code,
        statusCode: statusCode,
        language: language,
      );

      final data = responseData is Map<String, dynamic>
          ? responseData['data']
          : null;

      if (statusCode == 401) {
        return handler.reject(
          err.copyWith(
            error: UnauthorizedException(message: message, code: code),
          ),
        );
      }

      return handler.reject(
        err.copyWith(
          error: ServerException(
            statusCode: statusCode,
            message: message,
            code: code,
            data: data,
          ),
        ),
      );
    }

    handler.next(err);
  }
}
