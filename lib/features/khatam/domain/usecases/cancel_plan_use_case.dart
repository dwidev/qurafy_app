import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_repository.dart';
import '../services/khatam_widget_data_service.dart';

@injectable
class CancelPlanUseCase extends UseCase<void, String> {
  final KhatamRepository _repository;
  final KhatamWidgetDataService _widgetData;

  const CancelPlanUseCase(this._repository, this._widgetData);

  @override
  Future<void> processCall(String planId) async {
    await _repository.cancelPlan(planId);
    await _widgetData.clear();
  }
}
