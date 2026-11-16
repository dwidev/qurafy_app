import 'package:injectable/injectable.dart';

import '../../domain/entities/milestone_progress.dart';
import '../../domain/repositories/milestone_repository.dart';
import '../datasources/milestone_remote_data_source.dart';

@LazySingleton(as: MilestoneRepository)
class MilestoneRepositoryImpl implements MilestoneRepository {
  final MilestoneRemoteDataSource _remoteDataSource;

  const MilestoneRepositoryImpl(this._remoteDataSource);

  @override
  Future<MilestoneProgress> getMilestones() {
    return _remoteDataSource.getMilestones();
  }
}
