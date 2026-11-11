import 'package:injectable/injectable.dart';

import '../repositories/qibla_repository.dart';

/// Stream mentah seperti `WatchRemindersUseCase`: kegagalan sensor sudah
/// ditangani di BLoC lewat `onError`.
@injectable
class WatchCompassHeadingUseCase {
  final QiblaRepository _repository;

  const WatchCompassHeadingUseCase(this._repository);

  Stream<double> call() => _repository.watchHeading();
}
