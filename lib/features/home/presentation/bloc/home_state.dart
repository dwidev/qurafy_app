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
  final String? calendarErrorCode;

  final bool isPlanLoading;
  final bool isGroupLoading;

  /// Pesan gagal memuat plan/jadwal. Kartu plan menampilkan tombol coba lagi.
  final String? planError;
  final String? planErrorCode;

  /// Pesan gagal memuat grup. Kartu grup menampilkan tombol coba lagi.
  final String? groupError;
  final String? groupErrorCode;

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
    this.calendarErrorCode,
    this.isPlanLoading = false,
    this.isGroupLoading = false,
    this.planError,
    this.planErrorCode,
    this.groupError,
    this.groupErrorCode,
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
    String? calendarErrorCode,
    bool clearCalendarError = false,
    bool clearGroup = false,
    bool? isPlanLoading,
    bool? isGroupLoading,
    String? planError,
    String? planErrorCode,
    String? groupError,
    String? groupErrorCode,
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
      calendarErrorCode: clearCalendarError ? null : calendarErrorCode,
      isPlanLoading: isPlanLoading ?? this.isPlanLoading,
      isGroupLoading: isGroupLoading ?? this.isGroupLoading,
      planError: clearPlanError ? null : (planError ?? this.planError),
      planErrorCode: clearPlanError ? null : planErrorCode,
      groupError: clearGroupError ? null : (groupError ?? this.groupError),
      groupErrorCode: clearGroupError ? null : groupErrorCode,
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
    calendarErrorCode,
    isPlanLoading,
    isGroupLoading,
    planError,
    planErrorCode,
    groupError,
    groupErrorCode,
  ];
}

class HomeEmpty extends HomeState {
  const HomeEmpty();
}

class HomeError extends HomeState {
  final String message;
  final String? code;

  const HomeError(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}
