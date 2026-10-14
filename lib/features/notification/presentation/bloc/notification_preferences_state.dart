import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_preferences.dart';

abstract class NotificationPreferencesState extends Equatable {
  const NotificationPreferencesState();

  @override
  List<Object?> get props => [];
}

class NotificationPreferencesInitial extends NotificationPreferencesState {
  const NotificationPreferencesInitial();
}

class NotificationPreferencesLoading extends NotificationPreferencesState {
  const NotificationPreferencesLoading();
}

class NotificationPreferencesError extends NotificationPreferencesState {
  final String message;

  const NotificationPreferencesError(this.message);

  @override
  List<Object?> get props => [message];
}

class NotificationPreferencesLoaded extends NotificationPreferencesState {
  final NotificationPreferences preferences;

  final bool isActionInProgress;

  /// Pesan kegagalan aksi terakhir, ditampilkan sekali lalu dibuang.
  final String? actionError;

  const NotificationPreferencesLoaded({
    required this.preferences,
    this.isActionInProgress = false,
    this.actionError,
  });

  NotificationPreferencesLoaded copyWith({
    NotificationPreferences? preferences,
    bool? isActionInProgress,
    String? actionError,
    bool clearFeedback = false,
  }) {
    return NotificationPreferencesLoaded(
      preferences: preferences ?? this.preferences,
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      actionError: clearFeedback ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [preferences, isActionInProgress, actionError];
}
