class ServerException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;

  /// Payload `data` dari body error, untuk kode yang membawa detail tambahan
  /// (mis. `maxGroups` pada `GROUP_HOST_LIMIT_EXCEEDED`).
  final Object? data;

  const ServerException({
    required this.message,
    this.code,
    this.statusCode,
    this.data,
  });

  @override
  String toString() =>
      'ServerException(code: $code, message: $message, statusCode: $statusCode)';
}

class UnauthorizedException implements Exception {
  final String message;
  final String? code;

  const UnauthorizedException({
    this.message = 'Unauthorized access',
    this.code = 'UNAUTHORIZED',
  });

  @override
  String toString() => 'UnauthorizedException(code: $code, message: $message)';
}

class NetworkException implements Exception {
  final String message;

  const NetworkException({
    this.message =
        'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.',
  });

  @override
  String toString() => 'NetworkException(message: $message)';
}

class CacheException implements Exception {
  final String message;

  const CacheException({this.message = 'Cache error'});

  @override
  String toString() => 'CacheException(message: $message)';
}
