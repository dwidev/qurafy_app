import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/habit_reminder.dart';
import '../repositories/habit_repository.dart';

class SaveHabitReminderParams extends Equatable {
  final String habitId;
  final bool enabled;
  final int hour;
  final int minute;

  const SaveHabitReminderParams({
    required this.habitId,
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  @override
  List<Object?> get props => [habitId, enabled, hour, minute];
}

@injectable
class SaveHabitReminderUseCase extends UseCase<void, SaveHabitReminderParams> {
  final HabitRepository _repository;

  const SaveHabitReminderUseCase(this._repository);

  @override
  Future<void> processCall(SaveHabitReminderParams params) {
    return _repository.saveHabitReminder(
      habitId: params.habitId,
      reminder: HabitReminder(
        enabled: params.enabled,
        time: HabitReminderTime(hour: params.hour, minute: params.minute),
      ),
    );
  }
}
