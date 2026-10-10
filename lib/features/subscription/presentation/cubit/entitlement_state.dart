import 'package:equatable/equatable.dart';

import '../../domain/entities/entitlement.dart';

abstract class EntitlementState extends Equatable {
  const EntitlementState();

  @override
  List<Object?> get props => [];
}

class EntitlementInitial extends EntitlementState {
  const EntitlementInitial();
}

class EntitlementLoading extends EntitlementState {
  const EntitlementLoading();
}

class EntitlementLoaded extends EntitlementState {
  final Entitlement entitlement;

  const EntitlementLoaded(this.entitlement);

  @override
  List<Object?> get props => [entitlement];
}

class EntitlementError extends EntitlementState {
  final String message;
  final Entitlement fallback;

  const EntitlementError(this.message, {this.fallback = Entitlement.free});

  @override
  List<Object?> get props => [message, fallback];
}

extension EntitlementStateEx on EntitlementState {
  Entitlement? get entitlementOrNull => switch (this) {
    EntitlementLoaded(:final entitlement) => entitlement,
    EntitlementError(:final fallback) => fallback,
    _ => null,
  };

  bool get isPro => switch (this) {
    EntitlementLoaded(:final entitlement) => entitlement.isPro,
    EntitlementError(:final fallback) => fallback.isPro,
    _ => false,
  };

  bool hasFeature(String key) => entitlementOrNull?.hasFeature(key) ?? false;
}
