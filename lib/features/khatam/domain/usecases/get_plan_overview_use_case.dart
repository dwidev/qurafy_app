import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_overview.dart';
import '../repositories/khatam_repository.dart';
import '../services/khatam_widget_data_service.dart';

@injectable
class GetPlanOverviewUseCase extends UseCase<KhatamOverview, String?> {
  final KhatamRepository _repository;
  final KhatamWidgetDataService _widgetData;

  const GetPlanOverviewUseCase(this._repository, this._widgetData);

  @override
  Future<KhatamOverview> processCall(String? planId) async {
    final overview = await _repository.getPlanOverview(planId: planId);
    await _widgetData.sync(overview);
    return overview;
  }
}
