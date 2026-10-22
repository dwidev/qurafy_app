import 'package:equatable/equatable.dart';

import '../../domain/entities/subscription_plan.dart';

sealed class SubscriptionPlansState extends Equatable {
  const SubscriptionPlansState();

  @override
  List<Object?> get props => [];
}

class SubscriptionPlansInitial extends SubscriptionPlansState {
  const SubscriptionPlansInitial();
}

class SubscriptionPlansLoading extends SubscriptionPlansState {
  const SubscriptionPlansLoading();
}

class SubscriptionPlansLoaded extends SubscriptionPlansState {
  /// Sudah terurut menurut `sortOrder` oleh usecase.
  final List<SubscriptionPlan> plans;

  const SubscriptionPlansLoaded(this.plans);

  /// Server membalas tapi tidak menawarkan satu paket pun. Dibedakan dari
  /// error supaya UI tidak menyesatkan ("gagal memuat" vs "belum ada paket").
  bool get isEmpty => plans.isEmpty;

  @override
  List<Object?> get props => [plans];
}

class SubscriptionPlansError extends SubscriptionPlansState {
  final String message;

  const SubscriptionPlansError(this.message);

  @override
  List<Object?> get props => [message];
}
