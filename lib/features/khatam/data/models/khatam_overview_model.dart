import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/khatam_schedules_summary.dart';
import 'khatam_plan_model.dart';
import 'khatam_schedule_model.dart';
import 'khatam_schedules_summary_model.dart';

class KhatamOverviewModel extends KhatamOverview {
  const KhatamOverviewModel({
    super.plan,
    super.todaySchedule,
    super.schedules = const [],
    super.consistency = const [],
    super.schedulesSummary = const KhatamSchedulesSummary.zero(),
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
    super.hasMissedSchedule = false,
    super.missedDaysCount = 0,
  });

  @override
  KhatamOverviewModel copyWith({
    KhatamPlan? plan,
    KhatamSchedule? todaySchedule,
    List<KhatamSchedule>? schedules,
    List<KhatamConsistencyDay>? consistency,
    KhatamSchedulesSummary? schedulesSummary,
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
    bool? hasMissedSchedule,
    int? missedDaysCount,
  }) {
    return KhatamOverviewModel(
      plan: plan ?? this.plan,
      todaySchedule: todaySchedule ?? this.todaySchedule,
      schedules: schedules ?? this.schedules,
      consistency: consistency ?? this.consistency,
      schedulesSummary: schedulesSummary ?? this.schedulesSummary,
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
      hasMissedSchedule: hasMissedSchedule ?? this.hasMissedSchedule,
      missedDaysCount: missedDaysCount ?? this.missedDaysCount,
    );
  }

  factory KhatamOverviewModel.fromJson(Map<String, dynamic> json) {
    // 1. Plan (§3.5: plan)
    KhatamPlanModel? plan;
    if (json['plan'] is Map<String, dynamic>) {
      plan = KhatamPlanModel.fromJson(json['plan'] as Map<String, dynamic>);
    }

    // 2. Progress (§3.5: progress: { dayNumber, totalDays, percentCompleted, daysRemaining, streak, exactDaysDone, hasMissedSchedule, missedDaysCount })
    final progressObj = json['progress'] as Map<String, dynamic>? ?? {};
    final totalDays =
        progressObj['totalDays'] as int? ?? (plan?.targetDays ?? 30);
    final completedDays = progressObj['exactDaysDone'] as int? ?? 0;
    final exactDaysDone = progressObj['exactDaysDone'] as int? ?? 0;
    final remainingDays =
        progressObj['daysRemaining'] as int? ?? (totalDays - exactDaysDone);
    final currentDay = progressObj['dayNumber'] as int? ?? 1;
    final streakDays = progressObj['streak'] as int? ?? 0;
    final progressPct = (progressObj['percentCompleted'] as num? ?? 0)
        .toDouble();
    final hasMissedSchedule =
        progressObj['hasMissedSchedule'] as bool? ?? false;
    final missedDaysCount =
        (progressObj['missedDaysCount'] as num?)?.toInt() ?? 0;

    // 3. SchedulesSummary (§3.5: schedulesSummary: { total, upcoming, completed })
    KhatamSchedulesSummary schedulesSummary =
        const KhatamSchedulesSummary.zero();
    if (json['schedulesSummary'] is Map<String, dynamic>) {
      schedulesSummary = KhatamSchedulesSummaryModel.fromJson(
        json['schedulesSummary'] as Map<String, dynamic>,
      );
    }

    // 4. Today schedule (§3.5: today)
    KhatamScheduleModel? todaySchedule;
    if (json['today'] is Map<String, dynamic>) {
      todaySchedule = KhatamScheduleModel.fromJson(
        json['today'] as Map<String, dynamic>,
      );
    }

    // 5. Schedules (§3.5: schedules)
    final schedulesRaw = json['schedules'] as List<dynamic>? ?? [];
    final schedules = schedulesRaw
        .whereType<Map<String, dynamic>>()
        .map((e) => KhatamScheduleModel.fromJson(e))
        .toList();

    // 6. Consistency (§3.5: consistency)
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

    // 7. Halaman terbaca (§3.5). Backend tidak mengirim `readPages` langsung,
    // jadi dihitung dari posisi baca terakhir jadwal hari ini; bila belum ada,
    // dari `endPosition` jadwal terakhir yang tuntas — sama seperti yang dipakai
    // `EditPlanSheet`.
    final totalPages = 604;
    final readPages = _resolveReadPages(todaySchedule, schedules);

    return KhatamOverviewModel(
      plan: plan,
      todaySchedule: todaySchedule,
      schedules: schedules,
      consistency: consistency,
      schedulesSummary: schedulesSummary,
      totalDays: totalDays,
      completedDays: completedDays,
      exactDaysDone: exactDaysDone,
      missedDays: missedDaysCount,
      remainingDays: remainingDays,
      currentDay: currentDay,
      totalPages: totalPages,
      readPages: readPages,
      progressPercentage: progressPct,
      status: plan?.status ?? 'active',
      streakDays: streakDays,
      hasMissedSchedule: hasMissedSchedule,
      missedDaysCount: missedDaysCount,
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
        'hasMissedSchedule': hasMissedSchedule,
        'missedDaysCount': missedDaysCount,
      },
      'schedulesSummary': (schedulesSummary is KhatamSchedulesSummaryModel)
          ? (schedulesSummary as KhatamSchedulesSummaryModel).toJson()
          : {
              'total': schedulesSummary.total,
              'upcoming': schedulesSummary.upcoming,
              'completed': schedulesSummary.completed,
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

/// Halaman terbaca untuk kartu progres. Backend tidak menyediakan `readPages`
/// langsung pada response overview, jadi diturunkan dari posisi baca jadwal:
/// posisi baca terakhir jadwal hari ini, atau `endPosition` jadwal tuntas yang
/// paling akhir sebagai fallback.
int _resolveReadPages(
  KhatamScheduleModel? todaySchedule,
  List<KhatamSchedule> schedules,
) {
  final todayPos = todaySchedule?.lastReadPosition;
  if (todayPos != null && todayPos.page > 0) {
    return todayPos.page;
  }

  for (final schedule in schedules.reversed) {
    if (schedule.isCompleted && schedule.endPosition.page > 0) {
      return schedule.endPosition.page;
    }
  }

  return 0;
}
