import 'package:equatable/equatable.dart';

import '../../../../core/constants/focus_lock_status.dart';

abstract class FocusLockEvent extends Equatable {
  const FocusLockEvent();

  @override
  List<Object?> get props => [];
}

/// Membaca pilihan aplikasi yang tersimpan. Tidak menyentuh native.
class FocusLockLoadRequested extends FocusLockEvent {
  const FocusLockLoadRequested();
}

/// Memasang shield untuk pilihan yang tersimpan.
class FocusLockApplyRequested extends FocusLockEvent {
  const FocusLockApplyRequested();
}

/// Membuka pemilihan aplikasi milik sistem lalu menyimpan hasilnya.
///
/// Hanya iOS: Android mengunci semua aplikasi lain sekaligus, jadi tidak ada
/// yang perlu dipilih (D-AD-3).
class FocusLockAppsPickRequested extends FocusLockEvent {
  const FocusLockAppsPickRequested();
}

/// Melepas shield.
class FocusLockReleaseRequested extends FocusLockEvent {
  const FocusLockReleaseRequested();
}

/// Membuka layar Pengaturan Android untuk izin yang belum diberikan.
///
/// Hanya berlaku di Android: tidak ada dialog izin untuk overlay, jadi user
/// hanya bisa menyalakannya dari Pengaturan.
class FocusLockPermissionSettingsRequested extends FocusLockEvent {
  final FocusLockPermissionSettings settings;

  const FocusLockPermissionSettingsRequested(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// Menyamakan shield dengan state sesi baca.
class FocusLockReconcileRequested extends FocusLockEvent {
  final bool hasActiveSession;

  const FocusLockReconcileRequested({required this.hasActiveSession});

  @override
  List<Object?> get props => [hasActiveSession];
}
