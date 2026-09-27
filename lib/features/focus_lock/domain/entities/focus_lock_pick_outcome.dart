import 'package:equatable/equatable.dart';

import 'focus_lock_config.dart';

/// Hasil permintaan pemilihan aplikasi.
///
/// Dua platform memakai alur berbeda, dan perbedaannya urusan domain, bukan UI:
/// - iOS membuka `FamilyActivityPicker` native, lalu langsung mengembalikan
///   [config] baru.
/// - Android tidak punya picker sistem. [isInAppPicker] menandai bahwa UI harus
///   membuka layar pemilihan milik Qurafy; [config] tidak berubah.
///
/// Kelas ini ada supaya BLoC bisa memilih tujuan tanpa bertanya platform.
class FocusLockPickOutcome extends Equatable {
  final bool isInAppPicker;
  final FocusLockConfig? config;

  const FocusLockPickOutcome({this.isInAppPicker = false, this.config});

  /// Pemilihan dilanjutkan di layar Flutter, bukan oleh native.
  const FocusLockPickOutcome.inAppPicker() : this(isInAppPicker: true);

  @override
  List<Object?> get props => [isInAppPicker, config];
}
