import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/habit.dart';
import '../repositories/habit_repository.dart';

class SetHabitPinnedParams extends Equatable {
  final String habitId;
  final bool isPinned;

  const SetHabitPinnedParams({required this.habitId, required this.isPinned});

  @override
  List<Object?> get props => [habitId, isPinned];
}

@injectable
class SetHabitPinnedUseCase extends UseCase<Habit, SetHabitPinnedParams> {
  final HabitRepository _repository;

  const SetHabitPinnedUseCase(this._repository);

  @override
  Future<Habit> processCall(SetHabitPinnedParams params) {
    return _repository.setHabitPinned(
      habitId: params.habitId,
      isPinned: params.isPinned,
    );
  }
}
