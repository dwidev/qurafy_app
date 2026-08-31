import 'package:flutter/foundation.dart';

import '../entities/khatam_plan.dart';

class GetActivePlan extends ValueNotifier<KhatamPlan?> {
  GetActivePlan._() : super(null);

  static final GetActivePlan instance = GetActivePlan._();

  KhatamPlan? execute() {
    return value;
  }

  void setActivePlan(KhatamPlan? plan) {
    value = plan;
  }
}
