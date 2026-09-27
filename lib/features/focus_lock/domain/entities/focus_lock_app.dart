import 'package:equatable/equatable.dart';

/// Satu aplikasi terpasang yang bisa dipilih user untuk dikunci.
///
/// Hanya ada di Android. iOS tidak pernah membocorkan daftar aplikasi ke app
/// pihak ketiga: picker-nya milik sistem dan Dart hanya menerima token opaque.
class FocusLockApp extends Equatable {
  final String packageName;
  final String label;

  /// Ikon PNG kecil dalam base64, atau `null` kalau native gagal membacanya.
  final String? iconPngBase64;

  /// Aplikasi bawaan sistem. Dipakai untuk urutan tampil, bukan untuk
  /// menyembunyikan: user tetap boleh mengunci aplikasi bawaan.
  final bool isSystem;

  const FocusLockApp({
    required this.packageName,
    required this.label,
    this.iconPngBase64,
    this.isSystem = false,
  });

  @override
  List<Object?> get props => [packageName, label, iconPngBase64, isSystem];
}
