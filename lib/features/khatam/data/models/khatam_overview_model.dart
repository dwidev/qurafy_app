import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import 'khatam_plan_model.dart';
import 'khatam_schedule_model.dart';

class KhatamOverviewModel extends KhatamOverview {
  const KhatamOverviewModel({
    super.plan,
    super.todaySchedule,
    super.schedules = const [],
    super.consistency = const [],
    required super.totalDays,
    required super.completedDays,
    super.exactDaysDone = 0,
    required super.missedDays,
    required super.remainingDays,
    required super.currentDay,
    required super.totalPages,
    required super.readPages,
    required super.progressPercentage,
    required super.status,
    required super.streakDays,
  });

  @override
  KhatamOverviewModel copyWith({
    KhatamPlan? plan,
    KhatamSchedule? todaySchedule,
    List<KhatamSchedule>? schedules,
    List<KhatamConsistencyDay>? consistency,
    int? totalDays,
    int? completedDays,
    int? exactDaysDone,
    int? missedDays,
    int? remainingDays,
    int? currentDay,
    int? totalPages,
    int? readPages,
    double? progressPercentage,
    String? status,
    int? streakDays,
  }) {
    return KhatamOverviewModel(
      plan: plan ?? this.plan,
      todaySchedule: todaySchedule ?? this.todaySchedule,
      schedules: schedules ?? this.schedules,
      consistency: consistency ?? this.consistency,
      totalDays: totalDays ?? this.totalDays,
      completedDays: completedDays ?? this.completedDays,
      exactDaysDone: exactDaysDone ?? this.exactDaysDone,
      missedDays: missedDays ?? this.missedDays,
      remainingDays: remainingDays ?? this.remainingDays,
      currentDay: currentDay ?? this.currentDay,
      totalPages: totalPages ?? this.totalPages,
      readPages: readPages ?? this.readPages,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      status: status ?? this.status,
      streakDays: streakDays ?? this.streakDays,
    );
  }

  factory KhatamOverviewModel.fromJson(Map<String, dynamic> json) {
    // 1. Plan
    KhatamPlanModel? plan;
    if (json['plan'] is Map<String, dynamic>) {
      plan = KhatamPlanModel.fromJson(json['plan'] as Map<String, dynamic>);
    }

    // 2. Progress
    final progressObj = json['progress'] is Map<String, dynamic>
        ? json['progress'] as Map<String, dynamic>
        : json;

    final totalDays =
        progressObj['totalDays'] as int? ??
        progressObj['total_days'] as int? ??
        (plan?.targetDays ?? 30);
    final completedDays =
        progressObj['completedDays'] as int? ??
        progressObj['completed_days'] as int? ??
        progressObj['exactDaysDone'] as int? ??
        progressObj['exact_days_done'] as int? ??
        0;
    final exactDaysDone =
        progressObj['exactDaysDone'] as int? ??
        progressObj['exact_days_done'] as int? ??
        completedDays;
    final missedDays =
        progressObj['missedDays'] as int? ??
        progressObj['missed_days'] as int? ??
        0;
    final remainingDays =
        progressObj['daysRemaining'] as int? ??
        progressObj['days_remaining'] as int? ??
        progressObj['remainingDays'] as int? ??
        progressObj['remaining_days'] as int? ??
        (totalDays - completedDays);
    final currentDay =
        progressObj['dayNumber'] as int? ??
        progressObj['day_number'] as int? ??
        progressObj['currentDay'] as int? ??
        progressObj['current_day'] as int? ??
        1;
    final streakDays =
        progressObj['streak'] as int? ??
        progressObj['streakDays'] as int? ??
        progressObj['streak_days'] as int? ??
        0;

    final totalPages =
        progressObj['totalPages'] as int? ??
        progressObj['total_pages'] as int? ??
        604;
    final readPages =
        progressObj['readPages'] as int? ??
        progressObj['read_pages'] as int? ??
        0;
    final progressPct =
        (progressObj['percentCompleted'] as num? ??
                progressObj['percent_completed'] as num? ??
                progressObj['progressPercentage'] as num? ??
                progressObj['progress_percentage'] as num? ??
                (totalDays > 0 ? (completedDays / totalDays) * 100 : 0))
            .toDouble();

    // 3. Today schedule
    KhatamScheduleModel? todaySchedule;
    final todayRaw =
        json['today'] ?? json['currentSchedule'] ?? json['current_schedule'];
    if (todayRaw is Map<String, dynamic> && todayRaw['id'] != null) {
      todaySchedule = KhatamScheduleModel.fromJson(todayRaw);
    }

    // 4. Schedules
    final schedulesRaw = json['schedules'] as List<dynamic>? ?? [];
    final schedules = schedulesRaw
        .whereType<Map<String, dynamic>>()
        .map((e) => KhatamScheduleModel.fromJson(e))
        .toList();

    // 5. Consistency
    final consistencyRaw = json['consistency'] as List<dynamic>? ?? [];
    final consistency = consistencyRaw
        .whereType<Map<String, dynamic>>()
        .map(
          (e) => KhatamConsistencyDay(
            date: e['date'] as String? ?? '',
            status: e['status'] as String? ?? 'upcoming',
          ),
        )
        .toList();

    return KhatamOverviewModel(
      plan: plan,
      todaySchedule: todaySchedule,
      schedules: schedules,
      consistency: consistency,
      totalDays: totalDays,
      completedDays: completedDays,
      exactDaysDone: exactDaysDone,
      missedDays: missedDays,
      remainingDays: remainingDays,
      currentDay: currentDay,
      totalPages: totalPages,
      readPages: readPages,
      progressPercentage: progressPct,
      status: plan?.status ?? json['status'] as String? ?? 'active',
      streakDays: streakDays,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (plan != null) 'plan': (plan as KhatamPlanModel).toJson(),
      'progress': {
        'dayNumber': currentDay,
        'totalDays': totalDays,
        'percentCompleted': progressPercentage,
        'daysRemaining': remainingDays,
        'streak': streakDays,
        'exactDaysDone': exactDaysDone,
      },
      if (todaySchedule != null)
        'today': (todaySchedule as KhatamScheduleModel).toJson(),
      'schedules': schedules
          .map((s) => (s as KhatamScheduleModel).toJson())
          .toList(),
      'consistency': consistency
          .map((c) => {'date': c.date, 'status': c.status})
          .toList(),
    };
  }
}
