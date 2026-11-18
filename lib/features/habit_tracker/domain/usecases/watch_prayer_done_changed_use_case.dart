import 'package:injectable/injectable.dart';

import '../entities/prayer_entry_result.dart';
import '../repositories/habit_repository.dart';

@injectable
class WatchPrayerDoneChangedUseCase {
  final HabitRepository _repository;

  const WatchPrayerDoneChangedUseCase(this._repository);

  Stream<PrayerEntryResult> call() => _repository.onPrayerDoneChanged;
}
