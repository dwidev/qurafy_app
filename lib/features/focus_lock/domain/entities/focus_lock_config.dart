import 'package:equatable/equatable.dart';

import '../../../../core/constants/focus_lock_status.dart';

/// Pilihan aplikasi yang dikunci user, seperti yang tersimpan di storage.
///
/// Isinya milik iOS saja: [selectionBlob] adalah payload base64 opaque yang
/// dibuat dan dibaca sisi iOS. Dart tidak pernah mem-parse, memvalidasi, atau
/// mengubah isinya. Batas ini ditegakkan lewat test.
///
/// Android tidak punya padanannya. Mode kunci menyeluruh mengunci semua
/// aplikasi lain tanpa daftar, jadi tidak ada pilihan yang perlu disimpan —
/// config Android hanya membawa [authStatus] dan [updatedAtMillis].
///
/// [selectionBlob] boleh kosong, dan itu berarti belum ada pilihan.
class FocusLockConfig extends Equatable {
  final String? selectionBlob;
  final String authStatus;
  final int blockedCount;
  final int updatedAtMillis;

  const FocusLockConfig({
    this.selectionBlob,
    this.authStatus = FocusLockAuthStatus.notDetermined,
    this.blockedCount = 0,
    this.updatedAtMillis = 0,
  });

  /// Benar kalau ada pilihan aplikasi yang bisa dipasang sebagai shield.
  bool get hasSelection => selectionBlob != null && blockedCount > 0;

  FocusLockConfig copyWith({
    String? selectionBlob,
    String? authStatus,
    int? blockedCount,
    int? updatedAtMillis,
  }) {
    return FocusLockConfig(
      selectionBlob: selectionBlob ?? this.selectionBlob,
      authStatus: authStatus ?? this.authStatus,
      blockedCount: blockedCount ?? this.blockedCount,
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
    );
  }

  @override
  List<Object?> get props => [
    selectionBlob,
    authStatus,
    blockedCount,
    updatedAtMillis,
  ];
}

/// State shield yang dibaca dari platform, bukan dari storage.
///
/// [isDndGranted] dan [isDndActive] selalu `false` di iOS: Jangan Ganggu bukan
/// bagian dari fitur ini di sana, dan barisnya tidak ditampilkan.
class FocusLockStatus extends Equatable {
  final bool isShieldActive;
  final bool isSelectionValid;
  final String authStatus;
  final bool isDndGranted;
  final bool isDndActive;

  const FocusLockStatus({
    required this.isShieldActive,
    required this.isSelectionValid,
    required this.authStatus,
    this.isDndGranted = false,
    this.isDndActive = false,
  });

  @override
  List<Object?> get props => [
    isShieldActive,
    isSelectionValid,
    authStatus,
    isDndGranted,
    isDndActive,
  ];
}

/// Hasil rekonsiliasi shield dengan state sesi baca.
enum FocusLockReconcileAction {
  /// Shield sudah sesuai dengan state sesi. Tidak ada yang dikerjakan.
  none,

  /// Ditemukan shield yatim: tidak ada sesi aktif tapi shield masih terpasang.
  /// Shield sudah dilepas.
  released,

  /// Pilihan tersimpan tidak lagi valid (misal aplikasinya dihapus user).
  /// User harus memilih ulang, bukan memasang ulang shield lama.
  ///
  /// Hanya iOS yang bisa sampai ke sini: Android tidak menyimpan daftar
  /// aplikasi, jadi tidak ada pilihan yang bisa jadi tidak valid.
  selectionInvalid,

  /// Platform tidak bisa memasang shield (iOS di bawah 16, atau OS lain).
  unsupported,
}
