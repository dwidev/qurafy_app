import 'package:equatable/equatable.dart';

/// Satu batang aktivitas mingguan grup: durasi & halaman pribadi vs grup.
class GroupWeeklyActivityBar extends Equatable {
  final String day;
  final DateTime date;
  final int personalDurationMinutes;
  final int groupDurationMinutes;
  final int personalPagesRead;
  final int groupPagesRead;
  final bool isToday;

  const GroupWeeklyActivityBar({
    required this.day,
    required this.date,
    required this.personalDurationMinutes,
    required this.groupDurationMinutes,
    required this.personalPagesRead,
    required this.groupPagesRead,
    required this.isToday,
  });

  @override
  List<Object?> get props => [
    day,
    date,
    personalDurationMinutes,
    groupDurationMinutes,
    personalPagesRead,
    groupPagesRead,
    isToday,
  ];
}
