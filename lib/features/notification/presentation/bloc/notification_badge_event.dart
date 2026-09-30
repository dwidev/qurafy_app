import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_unread_count.dart';

abstract class NotificationBadgeEvent extends Equatable {
  const NotificationBadgeEvent();

  @override
  List<Object?> get props => [];
}

/// Memuat lencana pertama kali. Dipakai sekali saat dashboard dibuka.
class NotificationBadgeLoadRequested extends NotificationBadgeEvent {
  const NotificationBadgeLoadRequested();
}

/// Menyegarkan lencana tanpa mengosongkan angkanya. Dipakai saat aplikasi
/// kembali ke depan: pemberitahuan yang lahir selagi aplikasi di latar sudah
/// dibuat server, jadi angkanya perlu dibaca ulang.
class NotificationBadgeRefreshRequested extends NotificationBadgeEvent {
  const NotificationBadgeRefreshRequested();
}

/// Jumlah belum dibaca berubah di luar layar ini — misalnya karena pengguna
/// menandai baca di daftar. Diteruskan sebagai event, bukan emit langsung,
/// supaya urutan state tetap ditentukan satu tempat.
class NotificationBadgeUnreadCountReceived extends NotificationBadgeEvent {
  final NotificationUnreadCount count;

  const NotificationBadgeUnreadCountReceived(this.count);

  @override
  List<Object?> get props => [count];
}
