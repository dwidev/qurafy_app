import 'package:equatable/equatable.dart';

import '../../domain/entities/analytics_data.dart';

abstract class AnalyticsState extends Equatable {
  const AnalyticsState();

  @override
  List<Object?> get props => [];
}

class AnalyticsInitial extends AnalyticsState {
  const AnalyticsInitial();
}

class AnalyticsLoading extends AnalyticsState {
  const AnalyticsLoading();
}

class AnalyticsLoaded extends AnalyticsState {
  final AnalyticsData data;
  final bool isRefreshing;

  const AnalyticsLoaded({required this.data, this.isRefreshing = false});

  AnalyticsLoaded copyWith({AnalyticsData? data, bool? isRefreshing}) {
    return AnalyticsLoaded(
      data: data ?? this.data,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [data, isRefreshing];
}

class AnalyticsFailure extends AnalyticsState {
  final String message;
  final bool proRequired;

  const AnalyticsFailure(this.message, {this.proRequired = false});

  @override
  List<Object?> get props => [message, proRequired];
}
