import 'package:equatable/equatable.dart';

enum OnboardingProfileStatus { initial, checking, required, saving, completed }

class OnboardingProfileState extends Equatable {
  final OnboardingProfileStatus status;
  final String? saveError;

  const OnboardingProfileState({
    this.status = OnboardingProfileStatus.initial,
    this.saveError,
  });

  bool get isDone => status == OnboardingProfileStatus.completed;

  bool get isRequired => status == OnboardingProfileStatus.required;

  @override
  List<Object?> get props => [status, saveError];
}
