import '../../domain/entities/khatam_group_analytics.dart';

/// DTO `SlotBreakdown` (`docs/api-contract.md` §3.20.0).
class SlotBreakdownModel extends KhatamSlotBreakdown {
  const SlotBreakdownModel({
    required super.done,
    required super.running,
    required super.scheduled,
    required super.missed,
    required super.open,
  });

  factory SlotBreakdownModel.fromJson(Map<String, dynamic> json) {
    return SlotBreakdownModel(
      done: json['done'] as int? ?? 0,
      running: json['running'] as int? ?? 0,
      scheduled: json['scheduled'] as int? ?? 0,
      missed: json['missed'] as int? ?? 0,
      open: json['open'] as int? ?? 0,
    );
  }
}
