import '../../../domain/repositories/khatam_repository.dart';

class PausePlanRequestModel {
  /// Tanggal saja (`YYYY-MM-DD`). Server menolak ISO 8601 penuh dengan jam.
  final String endDate;
  final String? reasonCode;
  final String? reasonNote;
  final String? requestId;

  const PausePlanRequestModel({
    required this.endDate,
    this.reasonCode,
    this.reasonNote,
    this.requestId,
  });

  factory PausePlanRequestModel.fromDomain(PausePlanParams params) {
    final end = params.endDate;
    final month = end.month.toString().padLeft(2, '0');
    final day = end.day.toString().padLeft(2, '0');
    final note = params.reasonNote?.trim();

    return PausePlanRequestModel(
      endDate: '${end.year.toString().padLeft(4, '0')}-$month-$day',
      reasonCode: params.reason?.code,
      // Catatan tanpa kode ditolak server, jadi catatan yatim tidak dikirim.
      reasonNote: params.reason == null || note == null || note.isEmpty
          ? null
          : note,
      requestId: params.requestId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'endDate': endDate,
      if (reasonCode != null) 'reasonCode': reasonCode,
      if (reasonNote != null) 'reasonNote': reasonNote,
      if (requestId != null) 'requestId': requestId,
    };
  }
}
