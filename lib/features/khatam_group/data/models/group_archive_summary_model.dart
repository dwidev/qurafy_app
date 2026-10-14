import '../../domain/entities/khatam_group_archive_summary.dart';
import 'group_model.dart';

/// DTO ringkasan arsip grup (`docs/api-contract.md` §3.20.0, §3.20.15).
class GroupArchiveSummaryModel extends KhatamGroupArchiveSummary {
  const GroupArchiveSummaryModel({
    required super.group,
    required super.status,
    required super.portionsDone,
    required super.portionsTotal,
    required super.memberCount,
  });

  factory GroupArchiveSummaryModel.fromJson(Map<String, dynamic> json) {
    return GroupArchiveSummaryModel(
      group: GroupModel.fromJson(json['group'] as Map<String, dynamic>),
      status: KhatamGroupArchiveStatus.fromWire(json['status'] as String?),
      portionsDone: json['portionsDone'] as int? ?? 0,
      portionsTotal: json['portionsTotal'] as int? ?? 0,
      memberCount: json['memberCount'] as int? ?? 0,
    );
  }
}
