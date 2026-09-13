import 'package:dio/dio.dart';

import 'error/exceptions.dart';

extension DioExceptionX on DioException {
  Object toDomainException() {
    final err = error;
    if (err is NetworkException) return err;
    if (err is UnauthorizedException) return err;
    if (err is ServerException) return err;
    if (err is CacheException) return err;

    return ServerException(
      statusCode: response?.statusCode,
      message: message ?? 'Unexpected network error',
    );
  }
}
