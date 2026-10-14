import 'package:dio/dio.dart';

import 'error/exceptions.dart';

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return handler.reject(err.copyWith(error: const NetworkException()));
    }

    if (err.response != null) {
      final statusCode = err.response?.statusCode;
      final responseData = err.response?.data;

      String message = 'An unexpected server error occurred.';
      String? code;

      if (responseData is Map<String, dynamic>) {
        message = responseData['message'] as String? ?? message;
        code = responseData['code'] as String?;
      }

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
