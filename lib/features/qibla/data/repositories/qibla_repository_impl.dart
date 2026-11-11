import 'package:injectable/injectable.dart';

import '../../domain/entities/qibla_direction.dart';
import '../../domain/repositories/qibla_repository.dart';
import '../datasources/qibla_compass_data_source.dart';
import '../datasources/qibla_local_data_source.dart';

@LazySingleton(as: QiblaRepository)
class QiblaRepositoryImpl implements QiblaRepository {
  final QiblaLocalDataSource _localDataSource;
  final QiblaCompassDataSource _compassDataSource;

  const QiblaRepositoryImpl(this._localDataSource, this._compassDataSource);

  @override
  Future<QiblaDirection> getQiblaDirection() async {
    final model = await _localDataSource.calculateDirection();
    return model.toDomain();
  }

  @override
  Stream<double> watchHeading() => _compassDataSource.watchHeading();
}
