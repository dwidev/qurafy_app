import 'package:injectable/injectable.dart';

import '../repositories/habit_repository.dart';

@injectable
class WatchHabitDeletedUseCase {
  final HabitRepository _repository;

  const WatchHabitDeletedUseCase(this._repository);

  Stream<String> call() => _repository.onHabitDeleted;
}
