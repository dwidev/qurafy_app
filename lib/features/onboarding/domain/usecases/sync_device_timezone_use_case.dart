import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failures.dart';
import '../../domain/entities/user_timezone.dart';
import 'resolve_device_timezone_use_case.dart';
import 'update_user_timezone_use_case.dart';

/// Menyinkronkan zona waktu perangkat ke server.
///
/// Resolve IANA timezone perangkat lalu kirim ke `PUT /api/v1/me/timezone`.
/// Tidak meminta izin lokasi — izin ditangani terpisah oleh
/// [LocationPermissionService] di lapisan presentasi.
@injectable
class SyncDeviceTimezoneUseCase {
  final ResolveDeviceTimezoneUseCase _resolveTimezone;
  final UpdateUserTimezoneUseCase _updateTimezone;

  const SyncDeviceTimezoneUseCase(this._resolveTimezone, this._updateTimezone);

  Future<Either<Failure, UserTimezone>> call() async {
    final timezone = await _resolveTimezone();
    return _updateTimezone(UpdateUserTimezoneParams(timezone));
  }
}
