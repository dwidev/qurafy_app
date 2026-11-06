import 'package:equatable/equatable.dart';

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

  final bool isPlanLoading;
  final bool isGroupLoading;

  const HomeLoaded({
    this.plan,
    this.currentSchedule,
    this.progress,
    this.group,
    this.habits = const [],
    this.isPlanLoading = false,
    this.isGroupLoading = false,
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
    bool clearGroup = false,
    bool? isPlanLoading,
    bool? isGroupLoading,
  }) {
    return HomeLoaded(
      plan: plan ?? this.plan,
      currentSchedule: currentSchedule ?? this.currentSchedule,
      progress: progress ?? this.progress,
      group: clearGroup ? null : (group ?? this.group),
      habits: habits ?? this.habits,
      isPlanLoading: isPlanLoading ?? this.isPlanLoading,
      isGroupLoading: isGroupLoading ?? this.isGroupLoading,
    );
  }

  @override
  List<Object?> get props => [
    plan,
    currentSchedule,
    progress,
    group,
    habits,
    isPlanLoading,
    isGroupLoading,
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
