import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure({required this.message, this.code});

  @override
  List<Object?> get props => [message, code];
}

class ServerFailure extends Failure {
  final int? statusCode;

  /// Payload `data` dari body error (mis. `maxGroups` pada
  /// `GROUP_HOST_LIMIT_EXCEEDED`).
  final Object? data;

  const ServerFailure({
    required super.message,
    super.code,
    this.statusCode,
    this.data,
  });

  @override
  List<Object?> get props => [message, code, statusCode, data];
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({
    super.message = 'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
    super.code = 'UNAUTHORIZED',
  });
}

class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message =
        'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.',
    super.code = 'NETWORK_ERROR',
  });
}

class CacheFailure extends Failure {
  const CacheFailure({
    super.message = 'Gagal membaca data dari penyimpanan lokal.',
    super.code = 'CACHE_ERROR',
  });
}

class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code = 'VALIDATION_ERROR',
  });
}

/// A failure raised by a native platform channel.
///
/// [code] carries the error code the native side sent (for example
/// `AUTH_DENIED` or `UNSUPPORTED_OS`), so callers can branch on the cause
/// instead of matching on the message.
class PlatformFailure extends Failure {
  const PlatformFailure({required super.message, super.code});
}
