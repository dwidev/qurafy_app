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
/// Di Android artinya bukan lagi "ada daftar aplikasi tersimpan", melainkan
/// "penjaga benar-benar sedang berjalan" — mode kunci menyeluruh tidak punya
/// daftar aplikasi untuk divalidasi.
class FocusLockReady extends FocusLockState {
  final FocusLockConfig? config;
  final String authStatus;
  final bool isShieldActive;
  final bool isSelectionValid;

  /// Izin Jangan Ganggu dipegang user. Android saja, selalu `false` di iOS.
  final bool isDndGranted;

  /// Rule Jangan Ganggu Qurafy sedang menyala. Android saja.
  final bool isDndActive;

  const FocusLockReady({
    this.config,
    this.authStatus = FocusLockAuthStatus.notDetermined,
    this.isShieldActive = false,
    this.isSelectionValid = true,
    this.isDndGranted = false,
    this.isDndActive = false,
  });

  bool get hasSelection => config?.hasSelection ?? false;

  int get blockedCount => config?.blockedCount ?? 0;

  @override
  List<Object?> get props => [
    config,
    authStatus,
    isShieldActive,
    isSelectionValid,
    isDndGranted,
    isDndActive,
  ];
}

class FocusLockFailure extends FocusLockState {
  final String message;

  /// Kode kegagalan dari platform, dipakai UI untuk memilih pesan terlokalisasi.
  final String? code;

  const FocusLockFailure(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}
