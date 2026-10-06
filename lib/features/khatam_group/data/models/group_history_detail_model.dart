import '../../domain/repositories/khatam_group_repository.dart';
import 'group_archive_summary_model.dart';
import 'group_member_model.dart';
import 'group_model.dart';

/// DTO detail riwayat grup (`docs/api-contract.md` §3.20.16).
class GroupHistoryDetailModel extends GroupHistoryDetail {
  const GroupHistoryDetailModel({
    required super.group,
    required super.members,
    required super.summary,
  });

  factory GroupHistoryDetailModel.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    final members = rawMembers
        .whereType<Map<String, dynamic>>()
        .map(GroupMemberModel.fromJson)
        .toList();

    return GroupHistoryDetailModel(
      group: GroupModel.fromJson(json['group'] as Map<String, dynamic>),
      members: members,
      summary: GroupArchiveSummaryModel.fromJson(
        json['summary'] as Map<String, dynamic>,
      ),
    );
  }
}
