import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/qibla_direction.dart';
import '../repositories/qibla_repository.dart';

@injectable
class GetQiblaDirectionUseCase extends UseCase<QiblaDirection, NoParams> {
  final QiblaRepository _repository;

  const GetQiblaDirectionUseCase(this._repository);

  @override
  Future<QiblaDirection> processCall(NoParams params) {
    return _repository.getQiblaDirection();
  }
}
