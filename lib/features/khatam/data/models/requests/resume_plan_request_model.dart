import '../../../domain/repositories/khatam_repository.dart';

class ResumePlanRequestModel {
  final String? requestId;

  const ResumePlanRequestModel({this.requestId});

  factory ResumePlanRequestModel.fromDomain(ResumePlanParams params) {
    return ResumePlanRequestModel(requestId: params.requestId);
  }

  Map<String, dynamic> toJson() {
    return {if (requestId != null) 'requestId': requestId};
  }
}
