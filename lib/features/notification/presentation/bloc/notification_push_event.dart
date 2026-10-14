import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_push_payload.dart';

abstract class NotificationPushEvent extends Equatable {
  const NotificationPushEvent();

  @override
  List<Object?> get props => [];
}

/// Memasang pekerjaan yang lahir dari push: mendaftarkan pesan pembuka dan
/// membaca pesan yang tiba selagi aplikasi di depan.
class NotificationPushStarted extends NotificationPushEvent {
  const NotificationPushStarted();
}

/// Pemberitahuan sistem diketuk, dari system tray maupun dari notifikasi yang
/// dirender aplikasi sendiri.
class SystemNotificationOpened extends NotificationPushEvent {
  final NotificationPushPayload payload;

  const SystemNotificationOpened(this.payload);

  @override
  List<Object?> get props => [payload];
}

/// Tombol "Matikan" pada notifikasi mutiara ayat.
class SystemNotificationDisabled extends NotificationPushEvent {
  final NotificationPushPayload payload;

  const SystemNotificationDisabled(this.payload);

  @override
  List<Object?> get props => [payload];
}

/// Tujuan sudah dibuka, jadi tidak boleh dibuka lagi saat state berikutnya
/// dibangun.
class NotificationPushNavigationConsumed extends NotificationPushEvent {
  const NotificationPushNavigationConsumed();
}
