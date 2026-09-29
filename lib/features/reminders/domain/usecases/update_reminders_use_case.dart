import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/reminder_settings.dart';
import '../entities/reminder_update.dart';
import '../repositories/reminder_repository.dart';

@injectable
class UpdateRemindersUseCase extends UseCase<ReminderSettings, ReminderUpdate> {
  final ReminderRepository _repository;

  const UpdateRemindersUseCase(this._repository);

  @override
  Future<ReminderSettings> processCall(ReminderUpdate params) {
    return _repository.updateReminders(params);
  }
}
