import '../network/error/failures.dart';

/// Asal kegagalan, dipakai untuk memilih judul dan subjudul UI yang seragam.
///
/// Hanya ada tiga: permintaan ke server yang gagal, perangkat yang tidak
/// tersambung, dan kesalahan di dalam aplikasi sendiri.
enum ErrorCategory { server, network, system }

/// Kategori dari kode kegagalan sisi klien.
///
/// Kode yang tidak dikenal berasal dari API (mis. `KHATAM_PLAN_NOT_FOUND`)
/// sehingga dihitung sebagai kegagalan server; kode klien yang sudah dikenal
/// dipetakan apa adanya.
ErrorCategory errorCategoryFromCode(String? code) {
  final value = code?.trim().toUpperCase() ?? '';
  if (value.isEmpty) return ErrorCategory.server;

  return switch (value) {
    'NETWORK_ERROR' => ErrorCategory.network,
    'CACHE_ERROR' ||
    'VALIDATION_ERROR' ||
    'UNEXPECTED_ERROR' => ErrorCategory.system,
    _ => ErrorCategory.server,
  };
}

/// Kategori dari [Failure] yang sudah dipetakan repository.
ErrorCategory errorCategoryFromFailure(Failure failure) {
  if (failure is NetworkFailure) return ErrorCategory.network;
  if (failure is ServerFailure) {
    return failure.statusCode == null
        ? ErrorCategory.system
        : ErrorCategory.server;
  }
  return ErrorCategory.system;
}
