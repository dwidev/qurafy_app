import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_target.dart';

/// Keadaan pekerjaan push pemberitahuan sistem.
///
/// Kegagalan tidak diberitahukan sebagai layar: pekerjaannya berjalan tanpa
/// diminta pengguna, dan menandai baca yang gagal tidak mengubah apa yang
/// pengguna lihat.
class NotificationPushState extends Equatable {
  /// Tujuan yang menunggu dibuka, bila ada.
  final NotificationTarget? pendingTarget;

  const NotificationPushState({this.pendingTarget});

  NotificationPushState copyWith({
    NotificationTarget? pendingTarget,
    bool clearPendingTarget = false,
  }) {
    return NotificationPushState(
      pendingTarget: clearPendingTarget
          ? null
          : (pendingTarget ?? this.pendingTarget),
    );
  }

  @override
  List<Object?> get props => [pendingTarget];
}
