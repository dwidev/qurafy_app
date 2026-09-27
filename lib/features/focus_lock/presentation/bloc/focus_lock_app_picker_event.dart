import 'package:equatable/equatable.dart';

import '../../../../core/constants/focus_lock_status.dart';

abstract class FocusLockAppPickerEvent extends Equatable {
  const FocusLockAppPickerEvent();

  @override
  List<Object?> get props => [];
}

/// Membaca izin, daftar aplikasi terpasang, dan pilihan yang tersimpan.
class FocusLockAppPickerLoadRequested extends FocusLockAppPickerEvent {
  const FocusLockAppPickerLoadRequested();
}

/// Membaca ulang status izin saja.
///
/// Dipakai saat user kembali dari Pengaturan Android: daftar aplikasinya tidak
/// berubah, jadi tidak perlu dibaca ulang.
class FocusLockAppPickerAuthRecheckRequested extends FocusLockAppPickerEvent {
  const FocusLockAppPickerAuthRecheckRequested();
}

class FocusLockAppPickerQueryChanged extends FocusLockAppPickerEvent {
  final String query;

  const FocusLockAppPickerQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class FocusLockAppPickerToggled extends FocusLockAppPickerEvent {
  final String packageName;

  const FocusLockAppPickerToggled(this.packageName);

  @override
  List<Object?> get props => [packageName];
}

class FocusLockAppPickerSaveRequested extends FocusLockAppPickerEvent {
  const FocusLockAppPickerSaveRequested();
}

/// Membuka layar Pengaturan Android untuk izin yang belum ada.
class FocusLockAppPickerPermissionSettingsRequested
    extends FocusLockAppPickerEvent {
  final FocusLockPermissionSettings settings;

  const FocusLockAppPickerPermissionSettingsRequested(this.settings);

  @override
  List<Object?> get props => [settings];
}
