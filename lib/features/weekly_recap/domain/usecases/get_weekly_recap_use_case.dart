import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/weekly_recap.dart';
import '../repositories/weekly_recap_repository.dart';

class GetWeeklyRecapParams extends Equatable {
  final String weekStart;

  const GetWeeklyRecapParams({required this.weekStart});

  @override
  List<Object?> get props => [weekStart];
}

@injectable
class GetWeeklyRecapUseCase extends UseCase<WeeklyRecap, GetWeeklyRecapParams> {
  final WeeklyRecapRepository _repository;

  const GetWeeklyRecapUseCase(this._repository);

  @override
  Future<WeeklyRecap> processCall(GetWeeklyRecapParams params) {
    return _repository.getWeeklyRecap(weekStart: params.weekStart);
  }
}
