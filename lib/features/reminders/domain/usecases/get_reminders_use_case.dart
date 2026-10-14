import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/reminder_settings.dart';
import '../repositories/reminder_repository.dart';

@injectable
class GetRemindersUseCase extends UseCase<ReminderSettings, NoParams> {
  final ReminderRepository _repository;

  const GetRemindersUseCase(this._repository);

  @override
  Future<ReminderSettings> processCall(NoParams params) {
    return _repository.getReminders();
  }
}
