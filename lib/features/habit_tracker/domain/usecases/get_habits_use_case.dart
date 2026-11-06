import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/habit.dart';
import '../entities/habit_day.dart';
import '../repositories/habit_repository.dart';

class GetHabitsParams extends Equatable {
  final HabitStatus status;
  final DateTime? from;
  final DateTime? to;

  const GetHabitsParams({this.status = HabitStatus.active, this.from, this.to});

  @override
  List<Object?> get props => [status, from, to];
}

@injectable
class GetHabitsUseCase extends UseCase<HabitDay, GetHabitsParams> {
  final HabitRepository _repository;

  const GetHabitsUseCase(this._repository);

  @override
  Future<HabitDay> processCall(GetHabitsParams params) {
    return _repository.getHabits(
      status: params.status,
      from: params.from,
      to: params.to,
    );
  }
}
