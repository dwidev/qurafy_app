import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/habit.dart';
import '../repositories/habit_repository.dart';

class CreateHabitParams extends Equatable {
  /// Draft dari halaman buat habit. `id` diabaikan — server yang menentukan.
  final Habit habit;

  const CreateHabitParams(this.habit);

  @override
  List<Object?> get props => [habit];
}

@injectable
class CreateHabitUseCase extends UseCase<Habit, CreateHabitParams> {
  final HabitRepository _repository;

  const CreateHabitUseCase(this._repository);

  @override
  Future<Habit> processCall(CreateHabitParams params) {
    return _repository.createHabit(params.habit);
  }
}
