import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/reminder_repository.dart';

/// Data perangkat yang didaftarkan ke server agar pengingat bisa dikirim.
class ReminderDeviceParams extends Equatable {
  final String token;

  /// `android`, `ios`, atau `web`.
  final String platform;

  /// Opsional; hanya untuk membedakan beberapa pemasangan pada satu pengguna.
  final String? deviceId;

  const ReminderDeviceParams({
    required this.token,
    required this.platform,
    this.deviceId,
  });

  @override
  List<Object?> get props => [token, platform, deviceId];
}

/// Mendaftarkan atau menyegarkan token push perangkat. Aman dipanggil
/// berulang: token yang sama hanya menempati satu baris di server.
@injectable
class RegisterDeviceUseCase extends UseCase<void, ReminderDeviceParams> {
  final ReminderRepository _repository;

  const RegisterDeviceUseCase(this._repository);

  @override
  Future<void> processCall(ReminderDeviceParams params) {
    if (params.token.trim().isEmpty) {
      throw const ServerException(
        message: '',
        code: 'REMINDER_DEVICE_TOKEN_MISSING',
      );
    }

    return _repository.registerDevice(
      token: params.token,
      platform: params.platform,
      deviceId: params.deviceId,
    );
  }
}
