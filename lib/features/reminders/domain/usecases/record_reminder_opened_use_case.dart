import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/reminder_repository.dart';

/// Mencatat bahwa pengingat dibuka, untuk metrik kegunaan.
///
/// `openedAt` sengaja tidak dikirim: penjaga di server menolak stempel waktu
/// yang lebih awal dari `sent_at`, dan jam perangkat yang meleset beberapa
/// menit sudah cukup untuk memicunya. Tanpa `openedAt`, server memakai
/// waktunya sendiri (`docs/reminders.md` §3.6).
@injectable
class RecordReminderOpenedUseCase extends UseCase<void, String> {
  final ReminderRepository _repository;

  const RecordReminderOpenedUseCase(this._repository);

  @override
  Future<void> processCall(String params) {
    if (params.trim().isEmpty) {
      throw const ServerException(message: '', code: 'REMINDER_LOG_ID_MISSING');
    }

    return _repository.recordOpened(params, source: 'push_tap');
  }
}
