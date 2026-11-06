import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/habit_repository.dart';

class DeleteHabitParams extends Equatable {
  final String habitId;

  const DeleteHabitParams(this.habitId);

  @override
  List<Object?> get props => [habitId];
}

@injectable
class DeleteHabitUseCase extends UseCase<void, DeleteHabitParams> {
  final HabitRepository _repository;

  const DeleteHabitUseCase(this._repository);

  @override
  Future<void> processCall(DeleteHabitParams params) {
    return _repository.deleteHabit(params.habitId);
  }
}
