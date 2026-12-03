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

  const UnauthorizedException({this.message = '', this.code = 'UNAUTHORIZED'});

  @override
  String toString() => 'UnauthorizedException(code: $code, message: $message)';
}

class NetworkException implements Exception {
  final String message;
  final String? code;

  const NetworkException({this.message = '', this.code = 'NETWORK_ERROR'});

  @override
  String toString() => 'NetworkException(code: $code, message: $message)';
}

class CacheException implements Exception {
  final String message;
  final String? code;

  const CacheException({this.message = '', this.code = 'CACHE_ERROR'});

  @override
  String toString() => 'CacheException(code: $code, message: $message)';
}
