import 'package:injectable/injectable.dart';

import '../../domain/entities/weekly_recap.dart';
import '../../domain/repositories/weekly_recap_repository.dart';
import '../datasources/weekly_recap_local_data_source.dart';
import '../datasources/weekly_recap_remote_data_source.dart';

@LazySingleton(as: WeeklyRecapRepository)
class WeeklyRecapRepositoryImpl implements WeeklyRecapRepository {
  final WeeklyRecapRemoteDataSource _remoteDataSource;
  final WeeklyRecapLocalDataSource _localDataSource;

  const WeeklyRecapRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
  );

  @override
  Future<WeeklyRecap> getWeeklyRecap({required String weekStart}) {
    return _remoteDataSource.getWeeklyRecap(weekStart: weekStart);
  }

  @override
  Future<bool> isDismissed(String weekStart) {
    return _localDataSource.isDismissed(weekStart);
  }

  @override
  Future<void> markDismissed(String weekStart) {
    return _localDataSource.markDismissed(weekStart);
  }
}
