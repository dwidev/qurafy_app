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

/// Membuka picker aplikasi native.
class FocusLockAppsPickRequested extends FocusLockEvent {
  const FocusLockAppsPickRequested();
}

/// Memasang shield untuk pilihan yang tersimpan.
class FocusLockApplyRequested extends FocusLockEvent {
  const FocusLockApplyRequested();
}

/// Melepas shield.
class FocusLockReleaseRequested extends FocusLockEvent {
  const FocusLockReleaseRequested();
}

/// Membuka layar Pengaturan Android untuk izin yang belum diberikan.
///
/// Hanya berlaku di Android: tidak ada dialog izin untuk akses pakai maupun
/// overlay, keduanya hanya bisa dinyalakan user dari Pengaturan.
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
