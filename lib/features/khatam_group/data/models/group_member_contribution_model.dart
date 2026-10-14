import '../../domain/entities/khatam_group_analytics.dart';
import 'group_member_model.dart';

/// DTO `MemberContribution` (`docs/api-contract.md` §3.20.0).
class GroupMemberContributionModel extends KhatamMemberContribution {
  const GroupMemberContributionModel({
    required super.member,
    required super.portionsDone,
    required super.portionsTaken,
  });

  factory GroupMemberContributionModel.fromJson(Map<String, dynamic> json) {
    return GroupMemberContributionModel(
      member: GroupMemberModel.fromJson(json['member'] as Map<String, dynamic>),
      portionsDone: json['portionsDone'] as int? ?? 0,
      portionsTaken: json['portionsTaken'] as int? ?? 0,
    );
  }
}
