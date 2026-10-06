import '../../../domain/repositories/khatam_group_repository.dart';

/// DTO request gabung grup (`docs/api-contract.md` §3.20.8).
class JoinGroupRequestModel {
  final String code;
  final String personalPlanAction;

  const JoinGroupRequestModel({
    required this.code,
    this.personalPlanAction = 'keep',
  });

  factory JoinGroupRequestModel.fromDomain(JoinGroupParams params) {
    return JoinGroupRequestModel(
      code: params.code,
      personalPlanAction: params.personalPlanAction,
    );
  }

  Map<String, dynamic> toJson() {
    return {'code': code, 'personalPlanAction': personalPlanAction};
  }
}
