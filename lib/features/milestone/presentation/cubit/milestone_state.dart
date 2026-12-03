import 'package:equatable/equatable.dart';

import '../../domain/entities/milestone_progress.dart';

abstract class MilestoneState extends Equatable {
  const MilestoneState();

  @override
  List<Object?> get props => [];
}

class MilestoneInitial extends MilestoneState {
  const MilestoneInitial();
}

class MilestoneLoading extends MilestoneState {
  const MilestoneLoading();
}

class MilestoneLoaded extends MilestoneState {
  final MilestoneProgress progress;

  const MilestoneLoaded(this.progress);

  @override
  List<Object?> get props => [progress];
}

class MilestoneError extends MilestoneState {
  final String message;
  final String? code;

  const MilestoneError(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}
