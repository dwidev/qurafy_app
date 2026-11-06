import 'package:injectable/injectable.dart';

import '../entities/habit_entry_result.dart';
import '../repositories/habit_repository.dart';

@injectable
class WatchHabitEntryChangedUseCase {
  final HabitRepository _repository;

  const WatchHabitEntryChangedUseCase(this._repository);

  Stream<HabitEntryResult> call() => _repository.onHabitEntryChanged;
}
