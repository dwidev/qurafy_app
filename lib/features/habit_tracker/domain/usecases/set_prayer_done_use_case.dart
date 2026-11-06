import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/prayer_entry_result.dart';
import '../repositories/habit_repository.dart';

class SetPrayerDoneParams extends Equatable {
  final String prayerKey;
  final DateTime date;

  /// Status absolut: `true` menandai selesai, `false` membatalkan.
  final bool done;

  const SetPrayerDoneParams({
    required this.prayerKey,
    required this.date,
    required this.done,
  });

  @override
  List<Object?> get props => [prayerKey, date, done];
}

@injectable
class SetPrayerDoneUseCase
    extends UseCase<PrayerEntryResult, SetPrayerDoneParams> {
  final HabitRepository _repository;

  const SetPrayerDoneUseCase(this._repository);

  @override
  Future<PrayerEntryResult> processCall(SetPrayerDoneParams params) {
    return _repository.setPrayerDone(
      prayerKey: params.prayerKey,
      date: params.date,
      done: params.done,
    );
  }
}
