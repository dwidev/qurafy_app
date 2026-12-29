import 'package:injectable/injectable.dart';

import '../../domain/entities/haid_pause.dart';
import '../../domain/entities/haid_period.dart';
import '../../domain/entities/haid_summary.dart';
import '../../domain/repositories/haid_repository.dart';
import '../datasources/haid_remote_data_source.dart';
import '../models/requests/create_haid_period_request_model.dart';
import '../models/requests/end_haid_period_request_model.dart';
import '../models/requests/update_haid_period_request_model.dart';

@LazySingleton(as: HaidRepository)
class HaidRepositoryImpl implements HaidRepository {
  final HaidRemoteDataSource _remoteDataSource;

  const HaidRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<HaidPeriod>> getPeriods() {
    return _remoteDataSource.getPeriods();
  }

  @override
  Future<HaidSummary> getSummary() {
    return _remoteDataSource.getSummary();
  }

  @override
  Future<HaidPeriod> createPeriod({
    required DateTime startedOn,
    DateTime? endedOn,
    String? note,
  }) {
    return _remoteDataSource.createPeriod(
      CreateHaidPeriodRequestModel.fromDomain(
        startedOn: startedOn,
        endedOn: endedOn,
        note: note,
      ),
    );
  }

  @override
  Future<HaidPeriod> updatePeriod(
    String id, {
    DateTime? startedOn,
    DateTime? endedOn,
    String? note,
  }) {
    return _remoteDataSource.updatePeriod(
      id,
      UpdateHaidPeriodRequestModel.fromDomain(
        startedOn: startedOn,
        endedOn: endedOn,
        note: note,
      ),
    );
  }

  @override
  Future<HaidEndResult> endPeriod({
    required String id,
    required DateTime endedOn,
    required HaidPlanAdjustment planAdjustment,
    HaidResumeOn resumeOn = HaidResumeOn.tomorrow,
  }) {
    return _remoteDataSource.endPeriod(
      id,
      EndHaidPeriodRequestModel.fromDomain(
        endedOn: endedOn,
        planChoice: planAdjustment.wireValue,
        resumeOn: resumeOn.wireValue,
      ),
    );
  }

  @override
  Future<void> deletePeriod(String id) {
    return _remoteDataSource.deletePeriod(id);
  }
}
