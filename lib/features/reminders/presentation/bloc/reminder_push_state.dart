import 'package:equatable/equatable.dart';

class ReminderPushState extends Equatable {
  /// Permintaan sekali pakai untuk membuka jadwal hari ini. Dibuang lewat
  /// `ReminderPushNavigationConsumed` setelah dipakai.
  final bool shouldOpenToday;

  /// Pesan kegagalan terakhir dari pekerjaan latar (pendaftaran token atau
  /// pencatatan ketukan). Tidak ditampilkan sebagai layar: pekerjaan ini
  /// berjalan tanpa diminta pengguna.
  final String? failureMessage;

  const ReminderPushState({this.shouldOpenToday = false, this.failureMessage});

  ReminderPushState copyWith({
    bool? shouldOpenToday,
    String? failureMessage,
    bool clearFailure = false,
  }) {
    return ReminderPushState(
      shouldOpenToday: shouldOpenToday ?? this.shouldOpenToday,
      failureMessage: clearFailure
          ? null
          : (failureMessage ?? this.failureMessage),
    );
  }

  @override
  List<Object?> get props => [shouldOpenToday, failureMessage];
}
