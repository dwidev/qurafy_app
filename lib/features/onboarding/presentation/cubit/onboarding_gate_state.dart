import 'package:equatable/equatable.dart';

abstract class OnboardingGateState extends Equatable {
  const OnboardingGateState();

  @override
  List<Object?> get props => [];
}

class OnboardingGateInitial extends OnboardingGateState {
  const OnboardingGateInitial();
}

/// Sudah diketahui apakah onboarding lokasi perlu ditampilkan.
class OnboardingGateResolved extends OnboardingGateState {
  final bool showLocationPermission;

  const OnboardingGateResolved({required this.showLocationPermission});

  @override
  List<Object?> get props => [showLocationPermission];
}
