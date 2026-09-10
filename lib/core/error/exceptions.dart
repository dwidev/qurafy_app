class ServerException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;

  const ServerException({required this.message, this.code, this.statusCode});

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

  const NetworkException({this.message = 'No internet connection'});

  @override
  String toString() => 'NetworkException(message: $message)';
}

class CacheException implements Exception {
  final String message;

  const CacheException({this.message = 'Cache error'});

  @override
  String toString() => 'CacheException(message: $message)';
}
