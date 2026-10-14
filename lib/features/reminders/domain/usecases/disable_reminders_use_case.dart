import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/reminder_kind.dart';
import '../repositories/reminder_repository.dart';

/// Memadamkan pengingat dalam satu langkah. Params `null` berarti seluruh
/// jenis — dipakai aksi "matikan" yang tidak membaca keadaan lebih dulu.
@injectable
class DisableRemindersUseCase extends UseCase<void, ReminderKind?> {
  final ReminderRepository _repository;

  const DisableRemindersUseCase(this._repository);

  @override
  Future<void> processCall(ReminderKind? params) {
    return _repository.disableReminders(kind: params);
  }
}
