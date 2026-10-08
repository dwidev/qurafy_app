import '../../domain/entities/group_weekly_activity_bar.dart';

/// DTO `GroupWeeklyActivityBar` (`docs/api-contract.md` §3.20.20).
class GroupWeeklyActivityBarModel extends GroupWeeklyActivityBar {
  const GroupWeeklyActivityBarModel({
    required super.day,
    required super.date,
    required super.personalDurationMinutes,
    required super.groupDurationMinutes,
    required super.personalPagesRead,
    required super.groupPagesRead,
    required super.isToday,
  });

  factory GroupWeeklyActivityBarModel.fromJson(Map<String, dynamic> json) {
    return GroupWeeklyActivityBarModel(
      day: json['day'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      personalDurationMinutes: json['personalDurationMinutes'] as int? ?? 0,
      groupDurationMinutes: json['groupDurationMinutes'] as int? ?? 0,
      personalPagesRead: json['personalPagesRead'] as int? ?? 0,
      groupPagesRead: json['groupPagesRead'] as int? ?? 0,
      isToday: json['isToday'] as bool? ?? false,
    );
  }
}
