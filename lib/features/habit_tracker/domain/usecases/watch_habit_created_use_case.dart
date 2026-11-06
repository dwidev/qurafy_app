import 'package:injectable/injectable.dart';

import '../entities/habit.dart';
import '../repositories/habit_repository.dart';

@injectable
class WatchHabitCreatedUseCase {
  final HabitRepository _repository;

  const WatchHabitCreatedUseCase(this._repository);

  Stream<Habit> call() => _repository.onHabitCreated;
}
