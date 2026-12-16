import '../../domain/entities/haid_pause.dart';
import 'haid_period_model.dart';

class HaidEndResultModel extends HaidEndResult {
  const HaidEndResultModel({required super.period});

  factory HaidEndResultModel.fromJson(Map<String, dynamic> json) {
    return HaidEndResultModel(period: HaidPeriodModel.fromJson(json));
  }
}
