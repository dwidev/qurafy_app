import 'package:equatable/equatable.dart';

import '../../domain/entities/weekly_recap.dart';

abstract class WeeklyRecapState extends Equatable {
  const WeeklyRecapState();

  @override
  List<Object?> get props => [];
}

class WeeklyRecapInitial extends WeeklyRecapState {}

class WeeklyRecapLoading extends WeeklyRecapState {}

class WeeklyRecapLoaded extends WeeklyRecapState {
  final WeeklyRecap recap;

  const WeeklyRecapLoaded(this.recap);

  @override
  List<Object?> get props => [recap];
}

class WeeklyRecapEmpty extends WeeklyRecapState {
  final WeeklyRecap recap;

  const WeeklyRecapEmpty(this.recap);

  @override
  List<Object?> get props => [recap];
}

class WeeklyRecapError extends WeeklyRecapState {
  final String message;
  final String? code;

  const WeeklyRecapError(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}

class WeeklyRecapDismissed extends WeeklyRecapState {
  final String weekStart;

  const WeeklyRecapDismissed(this.weekStart);

  @override
  List<Object?> get props => [weekStart];
}
