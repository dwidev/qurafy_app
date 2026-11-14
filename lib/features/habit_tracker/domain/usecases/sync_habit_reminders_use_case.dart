import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/habit.dart';
import '../repositories/habit_reminder_scheduler.dart';

class SyncHabitRemindersParams extends Equatable {
  final List<Habit> habits;
  final DateTime now;

  const SyncHabitRemindersParams({required this.habits, required this.now});

  @override
  List<Object?> get props => [habits, now];
}

@injectable
class SyncHabitRemindersUseCase
    extends UseCase<void, SyncHabitRemindersParams> {
  final HabitReminderScheduler _scheduler;

  const SyncHabitRemindersUseCase(this._scheduler);

  @override
  Future<void> processCall(SyncHabitRemindersParams params) {
    return _scheduler.sync(params.habits, now: params.now);
  }
}
