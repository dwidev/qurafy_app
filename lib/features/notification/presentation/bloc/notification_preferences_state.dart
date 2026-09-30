import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_preferences.dart';

/// Penawaran waktu pengganti ketika server menolak jam kirim karena jatuh di
/// dalam jam tenang.
///
/// [options] diambil dari pesan server, bukan dihitung aplikasi: server yang
/// memegang batas pergeseran dan lebar jendela tenang. Bila pesannya tidak
/// memuat waktu yang bisa dibaca, daftarnya kosong dan hanya [message] yang
/// ditampilkan — gagal dengan lembut, bukan menawarkan waktu yang salah.
class NotificationSendHourSuggestion extends Equatable {
  final String message;
  final List<int> options;

  const NotificationSendHourSuggestion({
    required this.message,
    this.options = const [],
  });

  @override
  List<Object?> get props => [message, options];
}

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

  final NotificationSendHourSuggestion? sendHourSuggestion;

  const NotificationPreferencesLoaded({
    required this.preferences,
    this.isActionInProgress = false,
    this.actionError,
    this.sendHourSuggestion,
  });

  NotificationPreferencesLoaded copyWith({
    NotificationPreferences? preferences,
    bool? isActionInProgress,
    String? actionError,
    NotificationSendHourSuggestion? sendHourSuggestion,
    bool clearFeedback = false,
  }) {
    return NotificationPreferencesLoaded(
      preferences: preferences ?? this.preferences,
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      actionError: clearFeedback ? null : (actionError ?? this.actionError),
      sendHourSuggestion: clearFeedback
          ? null
          : (sendHourSuggestion ?? this.sendHourSuggestion),
    );
  }

  @override
  List<Object?> get props => [
    preferences,
    isActionInProgress,
    actionError,
    sendHourSuggestion,
  ];
}
