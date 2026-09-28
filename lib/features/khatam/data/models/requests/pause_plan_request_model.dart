import '../../../domain/repositories/khatam_repository.dart';

class PausePlanRequestModel {
  /// Tanggal saja (`YYYY-MM-DD`). Server menolak ISO 8601 penuh dengan jam.
  final String endDate;
  final String? requestId;

  const PausePlanRequestModel({required this.endDate, this.requestId});

  factory PausePlanRequestModel.fromDomain(PausePlanParams params) {
    final end = params.endDate;
    final month = end.month.toString().padLeft(2, '0');
    final day = end.day.toString().padLeft(2, '0');

    return PausePlanRequestModel(
      endDate: '${end.year.toString().padLeft(4, '0')}-$month-$day',
      requestId: params.requestId,
    );
  }

  Map<String, dynamic> toJson() {
    return {'endDate': endDate, if (requestId != null) 'requestId': requestId};
  }
}
