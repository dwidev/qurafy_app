import 'package:equatable/equatable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../domain/entities/focus_lock_app.dart';
import '../../domain/entities/focus_lock_config.dart';

abstract class FocusLockAppPickerState extends Equatable {
  const FocusLockAppPickerState();

  @override
  List<Object?> get props => [];
}

class FocusLockAppPickerInitial extends FocusLockAppPickerState {
  const FocusLockAppPickerInitial();
}

class FocusLockAppPickerLoading extends FocusLockAppPickerState {
  const FocusLockAppPickerLoading();
}

/// Daftar aplikasi siap dipilih.
///
/// [apps] sudah urut dan tidak difilter; penyaringan query dilakukan di
/// [visibleApps] supaya mengetik di kolom cari tidak perlu memuat ulang apa pun.
class FocusLockAppPickerReady extends FocusLockAppPickerState {
  final List<FocusLockApp> apps;
  final Set<String> selected;
  final String query;
  final String authStatus;

  /// Benar selama penyimpanan berjalan, supaya tombol simpan bisa dikunci
  /// tanpa menutupi daftarnya.
  final bool isSaving;

  /// Pesan gagal simpan, kalau ada. Berbeda dari [FocusLockAppPickerFailure]:
  /// daftarnya tetap tampil, jadi user bisa langsung memperbaiki pilihannya.
  final String? saveError;

  const FocusLockAppPickerReady({
    required this.apps,
    this.selected = const {},
    this.query = '',
    this.authStatus = FocusLockAuthStatus.notDetermined,
    this.isSaving = false,
    this.saveError,
  });

  /// Benar kalau izin platform sudah lengkap, jadi shield memang bisa dipasang.
  bool get isAuthorized => authStatus == FocusLockAuthStatus.approved;

  int get selectedCount => selected.length;

  bool isSelected(String packageName) => selected.contains(packageName);

  /// Aplikasi yang cocok dengan [query], dicocokkan ke nama tampil dan nama
  /// paket sekaligus: satu aplikasi sering dikenali user dari salah satunya.
  List<FocusLockApp> get visibleApps {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return apps;

    return apps
        .where(
          (app) =>
              app.label.toLowerCase().contains(needle) ||
              app.packageName.toLowerCase().contains(needle),
        )
        .toList();
  }

  FocusLockAppPickerReady copyWith({
    List<FocusLockApp>? apps,
    Set<String>? selected,
    String? query,
    String? authStatus,
    bool? isSaving,
    String? saveError,
    bool clearSaveError = false,
  }) {
    return FocusLockAppPickerReady(
      apps: apps ?? this.apps,
      selected: selected ?? this.selected,
      query: query ?? this.query,
      authStatus: authStatus ?? this.authStatus,
      isSaving: isSaving ?? this.isSaving,
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
    );
  }

  @override
  List<Object?> get props => [
    apps,
    selected,
    query,
    authStatus,
    isSaving,
    saveError,
  ];
}

/// Pilihan tersimpan. UI memakai state ini sebagai tanda untuk menutup layar.
class FocusLockAppPickerSaved extends FocusLockAppPickerState {
  final FocusLockConfig config;

  const FocusLockAppPickerSaved(this.config);

  @override
  List<Object?> get props => [config];
}

class FocusLockAppPickerFailure extends FocusLockAppPickerState {
  final String message;

  const FocusLockAppPickerFailure(this.message);

  @override
  List<Object?> get props => [message];
}
