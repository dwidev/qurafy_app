import 'package:equatable/equatable.dart';

import '../../domain/entities/quiet_hours.dart';
import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_settings.dart';

/// Penawaran waktu pengganti ketika server menolak jam kirim karena jatuh di
/// dalam jam tenang.
///
/// [options] diambil dari pesan server, bukan dihitung aplikasi: server yang
/// memegang batas pergeseran dan lebar jendela tenang. Bila pesannya tidak
/// memuat waktu yang bisa dibaca, daftarnya kosong dan hanya [message] yang
/// ditampilkan — gagal dengan lembut, bukan menawarkan waktu yang salah.
class SendHourSuggestion extends Equatable {
  final String message;
  final List<int> options;

  const SendHourSuggestion({required this.message, this.options = const []});

  @override
  List<Object?> get props => [message, options];
}

abstract class ReminderSettingsState extends Equatable {
  const ReminderSettingsState();

  @override
  List<Object?> get props => [];
}

class ReminderSettingsInitial extends ReminderSettingsState {
  const ReminderSettingsInitial();
}

class ReminderSettingsLoading extends ReminderSettingsState {
  const ReminderSettingsLoading();
}

class ReminderSettingsError extends ReminderSettingsState {
  final String message;

  const ReminderSettingsError(this.message);

  @override
  List<Object?> get props => [message];
}

class ReminderSettingsLoaded extends ReminderSettingsState {
  final ReminderSettings settings;

  /// Apakah izin notifikasi diberikan di tingkat sistem. Dipakai untuk
  /// mengarahkan ke pengaturan sistem, bukan untuk menyalakan pengingat.
  final bool permissionGranted;

  final bool isActionInProgress;

  /// Pesan kegagalan aksi terakhir, ditampilkan sekali lalu dibuang.
  final String? actionError;

  final SendHourSuggestion? sendHourSuggestion;

  /// True bila kegagalan aksi terakhir adalah penolakan Pro tier.
  final bool proRequired;

  const ReminderSettingsLoaded({
    required this.settings,
    this.permissionGranted = true,
    this.isActionInProgress = false,
    this.actionError,
    this.sendHourSuggestion,
    this.proRequired = false,
  });

  QuietHours get quietHours => settings.quietHours;

  bool isKindActive(ReminderKind kind) => settings.isKindActive(kind);

  ReminderSettingsLoaded copyWith({
    ReminderSettings? settings,
    bool? permissionGranted,
    bool? isActionInProgress,
    String? actionError,
    SendHourSuggestion? sendHourSuggestion,
    bool? proRequired,
    bool clearFeedback = false,
  }) {
    return ReminderSettingsLoaded(
      settings: settings ?? this.settings,
      permissionGranted: permissionGranted ?? this.permissionGranted,
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      actionError: clearFeedback ? null : (actionError ?? this.actionError),
      sendHourSuggestion: clearFeedback
          ? null
          : (sendHourSuggestion ?? this.sendHourSuggestion),
      proRequired: clearFeedback ? false : (proRequired ?? this.proRequired),
    );
  }

  @override
  List<Object?> get props => [
    settings,
    permissionGranted,
    isActionInProgress,
    actionError,
    sendHourSuggestion,
    proRequired,
  ];
}
