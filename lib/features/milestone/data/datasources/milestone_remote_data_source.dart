import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/milestone_progress_model.dart';

abstract class MilestoneRemoteDataSource {
  Future<MilestoneProgressModel> getMilestones();
}

@LazySingleton(as: MilestoneRemoteDataSource)
class MilestoneRemoteDataSourceImpl implements MilestoneRemoteDataSource {
  final DioClient _client;

  const MilestoneRemoteDataSourceImpl(this._client);

  @override
  Future<MilestoneProgressModel> getMilestones() async {
    final response = await _client.get(ApiEndpoints.milestones);
    final raw = response.data as Map<String, dynamic>;
    return MilestoneProgressModel.fromJson(raw['data'] as Map<String, dynamic>);
  }
}
