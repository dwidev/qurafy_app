import '../entities/focus_lock_config.dart';

abstract class FocusLockRepository {
  /// Config tersimpan, atau `null` kalau user belum pernah memilih aplikasi.
  Future<FocusLockConfig?> loadConfig();

  /// Meminta izin Screen Time lalu membuka picker aplikasi.
  ///
  /// Mengembalikan `null` kalau user membatalkan pemilihan.
  Future<FocusLockConfig?> pickApps();

  /// Memasang shield memakai [config] yang sudah tersimpan.
  Future<void> apply(FocusLockConfig config);

  /// Melepas seluruh shield.
  Future<void> release();

  /// Membaca state shield dari platform.
  Future<FocusLockStatus> status();
}
