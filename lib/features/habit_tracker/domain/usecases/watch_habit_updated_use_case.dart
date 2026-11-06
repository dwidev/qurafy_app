import 'package:injectable/injectable.dart';

import '../entities/habit.dart';
import '../repositories/habit_repository.dart';

@injectable
class WatchHabitUpdatedUseCase {
  final HabitRepository _repository;

  const WatchHabitUpdatedUseCase(this._repository);

  Stream<Habit> call() => _repository.onHabitUpdated;
}
