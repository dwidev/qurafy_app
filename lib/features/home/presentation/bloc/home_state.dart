import 'package:equatable/equatable.dart';

import '../../../journey/domain/entities/calendar_month.dart';
import '../../../khatam/domain/entities/khatam_plan.dart';
import '../../../khatam/domain/entities/khatam_progress.dart';
import '../../../khatam/domain/entities/khatam_schedule.dart';
import '../../../khatam_group/domain/entities/khatam_group.dart';
import '../../../habit_tracker/domain/entities/habit.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final KhatamPlan? plan;
  final KhatamSchedule? currentSchedule;
  final KhatamProgress? progress;
  final KhatamGroup? group;

  /// Habit hari ini dari `GET /api/v1/habits`, dipakai kartu pintasan Home.
  final List<Habit> habits;

  /// Bulan berjalan dari `GET /api/v1/calendar`, dipakai intip kalender.
  final CalendarMonth? calendarMonth;

  /// Agenda harian yang sudah dimuat, per `yyyy-MM-dd`.
  final Map<String, CalendarDay> calendarDays;

  /// Sedang memuat agenda harian untuk tanggal yang dipilih.
  final bool isCalendarLoading;

  final String? calendarError;

  final bool isPlanLoading;
  final bool isGroupLoading;

  /// Pesan gagal memuat plan/jadwal. Kartu plan menampilkan tombol coba lagi.
  final String? planError;

  /// Pesan gagal memuat grup. Kartu grup menampilkan tombol coba lagi.
  final String? groupError;

  const HomeLoaded({
    this.plan,
    this.currentSchedule,
    this.progress,
    this.group,
    this.habits = const [],
    this.calendarMonth,
    this.calendarDays = const {},
    this.isCalendarLoading = false,
    this.calendarError,
    this.isPlanLoading = false,
    this.isGroupLoading = false,
    this.planError,
    this.groupError,
  });

  bool get hasPlan => plan != null;

  bool get isPlanAbsent => !isPlanLoading && plan == null;

  bool get isGroupAbsent => !isGroupLoading && group == null;

  HomeLoaded copyWith({
    KhatamPlan? plan,
    KhatamSchedule? currentSchedule,
    KhatamProgress? progress,
    KhatamGroup? group,
    List<Habit>? habits,
    CalendarMonth? calendarMonth,
    Map<String, CalendarDay>? calendarDays,
    bool? isCalendarLoading,
    String? calendarError,
    bool clearCalendarError = false,
    bool clearGroup = false,
    bool? isPlanLoading,
    bool? isGroupLoading,
    String? planError,
    String? groupError,
    bool clearPlanError = false,
    bool clearGroupError = false,
  }) {
    return HomeLoaded(
      plan: plan ?? this.plan,
      currentSchedule: currentSchedule ?? this.currentSchedule,
      progress: progress ?? this.progress,
      group: clearGroup ? null : (group ?? this.group),
      habits: habits ?? this.habits,
      calendarMonth: calendarMonth ?? this.calendarMonth,
      calendarDays: calendarDays ?? this.calendarDays,
      isCalendarLoading: isCalendarLoading ?? this.isCalendarLoading,
      calendarError: clearCalendarError
          ? null
          : (calendarError ?? this.calendarError),
      isPlanLoading: isPlanLoading ?? this.isPlanLoading,
      isGroupLoading: isGroupLoading ?? this.isGroupLoading,
      planError: clearPlanError ? null : (planError ?? this.planError),
      groupError: clearGroupError ? null : (groupError ?? this.groupError),
    );
  }

  @override
  List<Object?> get props => [
    plan,
    currentSchedule,
    progress,
    group,
    habits,
    calendarMonth,
    calendarDays,
    isCalendarLoading,
    calendarError,
    isPlanLoading,
    isGroupLoading,
    planError,
    groupError,
  ];
}

class HomeEmpty extends HomeState {
  const HomeEmpty();
}

class HomeError extends HomeState {
  final String message;

  const HomeError(this.message);

  @override
  List<Object?> get props => [message];
}
