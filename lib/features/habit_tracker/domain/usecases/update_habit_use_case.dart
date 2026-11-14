import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/habit.dart';
import '../repositories/habit_repository.dart';

class UpdateHabitParams extends Equatable {
  final Habit habit;

  const UpdateHabitParams(this.habit);

  @override
  List<Object?> get props => [habit];
}

@injectable
class UpdateHabitUseCase extends UseCase<Habit, UpdateHabitParams> {
  final HabitRepository _repository;

  const UpdateHabitUseCase(this._repository);

  @override
  Future<Habit> processCall(UpdateHabitParams params) {
    return _repository.updateHabit(params.habit);
  }
}
