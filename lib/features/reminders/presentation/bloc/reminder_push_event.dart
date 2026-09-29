import 'package:equatable/equatable.dart';

import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_push_payload.dart';

abstract class ReminderPushEvent extends Equatable {
  const ReminderPushEvent();

  @override
  List<Object?> get props => [];
}

/// Dipanggil sekali saat akar aplikasi dipasang: mendaftarkan token yang
/// sudah ada dan memeriksa apakah aplikasi dibuka dari notifikasi.
class ReminderPushStarted extends ReminderPushEvent {
  const ReminderPushStarted();
}

class ReminderDeviceTokenReceived extends ReminderPushEvent {
  final String token;

  const ReminderDeviceTokenReceived(this.token);

  @override
  List<Object?> get props => [token];
}

/// Notifikasi diketuk: catat bahwa pengingat dibuka.
class ReminderNotificationOpened extends ReminderPushEvent {
  final ReminderPushPayload payload;
  final bool fromLaunch;

  const ReminderNotificationOpened(this.payload, {this.fromLaunch = false});

  @override
  List<Object?> get props => [payload, fromLaunch];
}

/// Aksi pada notifikasi yang dirender aplikasi: matikan pengingat.
class ReminderDisableRequested extends ReminderPushEvent {
  final ReminderKind? kind;
  final String? reminderLogId;

  const ReminderDisableRequested({this.kind, this.reminderLogId});

  @override
  List<Object?> get props => [kind, reminderLogId];
}

/// Membuang permintaan navigasi setelah dipakai, supaya layar yang dibangun
/// ulang tidak membuka jadwal hari ini lagi.
class ReminderPushNavigationConsumed extends ReminderPushEvent {
  const ReminderPushNavigationConsumed();
}
