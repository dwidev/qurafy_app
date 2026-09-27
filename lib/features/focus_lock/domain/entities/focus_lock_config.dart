import 'package:equatable/equatable.dart';

import '../../../../core/constants/focus_lock_status.dart';

/// Pilihan aplikasi yang dikunci user, seperti yang tersimpan di storage.
///
/// Penyimpanannya punya dua bentuk, tergantung platform yang memilih:
/// - iOS menyimpan [selectionBlob], payload base64 opaque yang dibuat dan
///   dibaca sisi iOS. Dart tidak pernah mem-parse, memvalidasi, atau mengubah
///   isinya. Batas ini ditegakkan lewat test.
/// - Android menyimpan [blockedPackages], daftar package name yang dipilih
///   user di layar picker Flutter. Tidak ada blob: sistem Android tidak
///   menyediakan token opaque, jadi daftarnya memang terbaca Dart.
///
/// Keduanya bisa kosong bersamaan, dan itu berarti belum ada pilihan.
class FocusLockConfig extends Equatable {
  final String? selectionBlob;
  final List<String> blockedPackages;
  final String authStatus;
  final int blockedCount;
  final int updatedAtMillis;

  const FocusLockConfig({
    this.selectionBlob,
    this.blockedPackages = const [],
    this.authStatus = FocusLockAuthStatus.notDetermined,
    this.blockedCount = 0,
    this.updatedAtMillis = 0,
  });

  /// Benar kalau ada pilihan aplikasi yang bisa dipasang sebagai shield.
  ///
  /// Dihitung dari bentuk mana pun yang terisi, supaya repository tidak perlu
  /// tahu platform mana yang sedang jalan.
  bool get hasSelection =>
      (selectionBlob != null && blockedCount > 0) || blockedPackages.isNotEmpty;

  /// Benar kalau pilihan ini berbentuk daftar paket, yaitu bentuk Android.
  ///
  /// Dipakai repository untuk memilih cara memasang shield, tanpa menebak dari
  /// `Platform` — `domain/` tetap murni Dart.
  bool get isAndroidShape => blockedPackages.isNotEmpty;

  FocusLockConfig copyWith({
    String? selectionBlob,
    List<String>? blockedPackages,
    String? authStatus,
    int? blockedCount,
    int? updatedAtMillis,
  }) {
    return FocusLockConfig(
      selectionBlob: selectionBlob ?? this.selectionBlob,
      blockedPackages: blockedPackages ?? this.blockedPackages,
      authStatus: authStatus ?? this.authStatus,
      blockedCount: blockedCount ?? this.blockedCount,
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
    );
  }

  @override
  List<Object?> get props => [
    selectionBlob,
    blockedPackages,
    authStatus,
    blockedCount,
    updatedAtMillis,
  ];
}

/// State shield yang dibaca dari platform, bukan dari storage.
class FocusLockStatus extends Equatable {
  final bool isShieldActive;
  final bool isSelectionValid;
  final String authStatus;

  const FocusLockStatus({
    required this.isShieldActive,
    required this.isSelectionValid,
    required this.authStatus,
  });

  @override
  List<Object?> get props => [isShieldActive, isSelectionValid, authStatus];
}

/// Hasil rekonsiliasi shield dengan state sesi baca.
enum FocusLockReconcileAction {
  /// Shield sudah sesuai dengan state sesi. Tidak ada yang dikerjakan.
  none,

  /// Ditemukan shield yatim: tidak ada sesi aktif tapi shield masih terpasang.
  /// Shield sudah dilepas.
  released,

  /// Selection tersimpan tidak lagi valid (misal aplikasinya dihapus user).
  /// User harus memilih ulang, bukan memasang ulang shield lama.
  selectionInvalid,

  /// Platform tidak bisa memasang shield (Android, atau iOS di bawah 16).
  unsupported,
}
