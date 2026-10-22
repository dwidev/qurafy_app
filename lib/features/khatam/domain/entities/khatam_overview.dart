import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/position.dart';
import 'khatam_plan.dart';
import 'khatam_schedule.dart';
import 'khatam_schedules_summary.dart';
import 'complete_schedule_result.dart';
import 'reading_session.dart';

class KhatamConsistencyDay extends Equatable {
  final String date;
  final String status; // 'completed', 'missed', 'today', 'upcoming'

  const KhatamConsistencyDay({required this.date, required this.status});

  KhatamConsistencyDay copyWith({String? date, String? status}) {
    return KhatamConsistencyDay(
      date: date ?? this.date,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [date, status];
}

class KhatamOverview extends Equatable {
  final KhatamPlan? plan;
  final KhatamSchedule? todaySchedule;
  final List<KhatamSchedule> schedules;
  final List<KhatamConsistencyDay> consistency;
  final KhatamSchedulesSummary schedulesSummary;
  final int totalDays;
  final int completedDays;
  final int exactDaysDone;
  final int missedDays;
  final int remainingDays;
  final int currentDay;
  final int totalPages;
  final int readPages;
  final double progressPercentage;
  final String status;
  final int streakDays;
  final bool hasMissedSchedule;
  final int missedDaysCount;

  const KhatamOverview({
    this.plan,
    this.todaySchedule,
    this.schedules = const [],
    this.consistency = const [],
    this.schedulesSummary = const KhatamSchedulesSummary.zero(),
    required this.totalDays,
    required this.completedDays,
    this.exactDaysDone = 0,
    required this.missedDays,
    required this.remainingDays,
    required this.currentDay,
    required this.totalPages,
    required this.readPages,
    required this.progressPercentage,
    required this.status,
    required this.streakDays,
    this.hasMissedSchedule = false,
    this.missedDaysCount = 0,
  });

  KhatamOverview copyWith({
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
    return KhatamOverview(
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

  @override
  List<Object?> get props => [
    plan,
    todaySchedule,
    schedules,
    consistency,
    schedulesSummary,
    totalDays,
    completedDays,
    exactDaysDone,
    missedDays,
    remainingDays,
    currentDay,
    totalPages,
    readPages,
    progressPercentage,
    status,
    streakDays,
    hasMissedSchedule,
    missedDaysCount,
  ];
}

extension KhatamOverviewMutationX on KhatamOverview {
  KhatamOverview applyReadingSession(ReadingSession session) {
    final updatedToday = todaySchedule?.id == session.scheduleId
        ? todaySchedule?.applyReadingSession(session)
        : todaySchedule;

    final updatedSchedules = schedules
        .map((s) => s.applyReadingSession(session))
        .toList();

    return copyWith(todaySchedule: updatedToday, schedules: updatedSchedules);
  }

  KhatamOverview applyScheduleCompleted(CompleteScheduleResult result) {
    Position? completedEndPos;

    final updatedSchedules = schedules.map((s) {
      if (s.id == result.scheduleId) {
        completedEndPos = s.endPosition;
        return s.applyScheduleCompleted(result);
      }
      return s;
    }).toList();

    final updatedToday = todaySchedule?.id == result.scheduleId
        ? todaySchedule?.applyScheduleCompleted(result)
        : todaySchedule;

    final updatedConsistency = consistency.map((c) {
      if (c.status == 'today' || c.status == 'pending') {
        return const KhatamConsistencyDay(
          date: '',
          status: 'completed',
        ).copyWith(date: c.date);
      }
      return c;
    }).toList();

    final updatedPlan = plan?.copyWith(
      status: result.isPlanCompleted ? 'completed' : plan?.status,
    );

    // `remaining` dan `hasNext` dibiarkan apa adanya: menyelesaikan satu
    // jadwal hari ini tidak mengubah jumlah hari yang tersisa sampai
    // `targetDate`. Nilainya akan disegarkan pada load berikutnya.
    final updatedSummary = KhatamSchedulesSummary(
      total: schedulesSummary.total,
      upcoming: (schedulesSummary.upcoming - 1).clamp(
        0,
        schedulesSummary.total,
      ),
      completed: schedulesSummary.completed + 1,
      remaining: schedulesSummary.remaining,
      hasNext: schedulesSummary.hasNext,
    );

    return copyWith(
      plan: updatedPlan,
      todaySchedule: updatedToday,
      schedules: updatedSchedules,
      consistency: updatedConsistency,
      schedulesSummary: updatedSummary,
      totalDays: result.progress.totalDays,
      completedDays: result.progress.exactDaysDone,
      exactDaysDone: result.progress.exactDaysDone,
      remainingDays: result.progress.daysRemaining,
      currentDay: result.progress.dayNumber,
      readPages: completedEndPos?.page ?? readPages,
      progressPercentage: result.progress.percentCompleted.toDouble(),
      streakDays: result.progress.streak,
      status: result.isPlanCompleted ? 'completed' : status,
      hasMissedSchedule: result.progress.hasMissedSchedule,
      missedDaysCount: result.progress.missedDaysCount,
    );
  }
}
