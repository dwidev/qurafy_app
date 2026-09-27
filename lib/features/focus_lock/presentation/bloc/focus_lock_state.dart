import 'package:equatable/equatable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../domain/entities/focus_lock_config.dart';

abstract class FocusLockState extends Equatable {
  const FocusLockState();

  @override
  List<Object?> get props => [];
}

class FocusLockInitial extends FocusLockState {
  const FocusLockInitial();
}

class FocusLockLoading extends FocusLockState {
  const FocusLockLoading();
}

/// State siap pakai untuk UI.
///
/// [isSelectionValid] hanya bisa dipastikan lewat rekonsiliasi dengan native.
/// Nilai `false` berarti aplikasi yang dulu dipilih sudah tidak ada, dan user
/// harus memilih ulang — bukan memasang ulang shield lama.
class FocusLockReady extends FocusLockState {
  final FocusLockConfig? config;
  final String authStatus;
  final bool isShieldActive;
  final bool isSelectionValid;

  const FocusLockReady({
    this.config,
    this.authStatus = FocusLockAuthStatus.notDetermined,
    this.isShieldActive = false,
    this.isSelectionValid = true,
  });

  bool get hasSelection => config?.hasSelection ?? false;

  int get blockedCount => config?.blockedCount ?? 0;

  @override
  List<Object?> get props => [
    config,
    authStatus,
    isShieldActive,
    isSelectionValid,
  ];
}

/// Pemilihan aplikasi harus dibuka di layar Qurafy, bukan oleh native.
///
/// Hanya muncul di Android. UI yang menampilkan baris kunci aplikasi wajib
/// mendengarkan state ini dan membuka layar pemilihan; sesudah layar itu
/// ditutup, UI memuat ulang config (`FocusLockLoadRequested`) supaya jumlah
/// aplikasi terkunci ikut terbarui.
class FocusLockPickerRequested extends FocusLockState {
  const FocusLockPickerRequested();
}

class FocusLockFailure extends FocusLockState {
  final String message;

  const FocusLockFailure(this.message);

  @override
  List<Object?> get props => [message];
}
