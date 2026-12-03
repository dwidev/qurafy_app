import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/reminder_repository.dart';

/// Mencabut token perangkat, dipakai saat pengguna keluar dari akun.
///
/// Tanpa langkah ini perangkat tetap menerima pengingat pengguna sebelumnya,
/// dan kegagalannya senyap karena server menjawab `200` untuk token yang
/// tidak dikenal (`docs/reminders.md` §3.5).
@injectable
class UnregisterDeviceUseCase extends UseCase<void, String> {
  final ReminderRepository _repository;

  const UnregisterDeviceUseCase(this._repository);

  @override
  Future<void> processCall(String params) {
    if (params.trim().isEmpty) {
      throw const ServerException(
        message: '',
        code: 'REMINDER_DEVICE_TOKEN_MISSING',
      );
    }

    return _repository.unregisterDevice(token: params);
  }
}
