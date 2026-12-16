import '../../domain/entities/haid_summary.dart';

class HaidSummaryModel extends HaidSummary {
  const HaidSummaryModel({
    super.completedPeriods,
    super.averageCycleDays,
    super.averagePeriodDays,
    super.predictedStartFrom,
    super.predictedStartTo,
    super.activePeriodId,
    super.periodLengthDays,
    super.activeExpectedEndOn,
  });

  factory HaidSummaryModel.fromJson(Map<String, dynamic> json) {
    return HaidSummaryModel(
      completedPeriods: _toInt(json['completedPeriods']),
      averageCycleDays: _toInt(json['averageCycleDays']),
      averagePeriodDays: _toInt(json['averagePeriodDays']),
      predictedStartFrom: _parseDate(json['predictedStartFrom']),
      predictedStartTo: _parseDate(json['predictedStartTo']),
      activePeriodId: json['activePeriodId'] as String?,
      periodLengthDays: _toInt(json['periodLengthDays']),
      activeExpectedEndOn: _parseDate(json['activeExpectedEndOn']),
    );
  }

  static int? _toInt(Object? value) => value is num ? value.toInt() : null;

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
}
