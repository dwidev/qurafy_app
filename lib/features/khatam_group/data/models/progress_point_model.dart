import '../../domain/entities/khatam_group_analytics.dart';

/// DTO `ProgressPoint` (`docs/api-contract.md` §3.20.0).
class ProgressPointModel extends KhatamProgressPoint {
  const ProgressPointModel({required super.date, required super.percent});

  factory ProgressPointModel.fromJson(Map<String, dynamic> json) {
    return ProgressPointModel(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      percent: (json['percent'] as num?)?.toInt() ?? 0,
    );
  }
}
