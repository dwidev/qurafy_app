import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/habit_entry_result.dart';
import '../repositories/habit_repository.dart';

class SetHabitEntryParams extends Equatable {
  final String habitId;
  final DateTime date;
  final int value;

  const SetHabitEntryParams({
    required this.habitId,
    required this.date,
    required this.value,
  });

  @override
  List<Object?> get props => [habitId, date, value];
}

@injectable
class SetHabitEntryUseCase
    extends UseCase<HabitEntryResult, SetHabitEntryParams> {
  final HabitRepository _repository;

  const SetHabitEntryUseCase(this._repository);

  @override
  Future<HabitEntryResult> processCall(SetHabitEntryParams params) {
    return _repository.setHabitEntry(
      habitId: params.habitId,
      date: params.date,
      value: params.value,
    );
  }
}
