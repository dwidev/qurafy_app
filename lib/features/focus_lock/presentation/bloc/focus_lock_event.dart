import 'package:equatable/equatable.dart';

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

/// Menyamakan shield dengan state sesi baca.
class FocusLockReconcileRequested extends FocusLockEvent {
  final bool hasActiveSession;

  const FocusLockReconcileRequested({required this.hasActiveSession});

  @override
  List<Object?> get props => [hasActiveSession];
}
