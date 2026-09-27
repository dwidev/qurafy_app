import '../../../../core/constants/focus_lock_status.dart';
import '../entities/focus_lock_app.dart';
import '../entities/focus_lock_config.dart';
import '../entities/focus_lock_pick_outcome.dart';

abstract class FocusLockRepository {
  /// Benar kalau pemilihan aplikasi dilakukan di layar Flutter, bukan lewat
  /// picker native. True di Android, false di iOS.
  bool get usesInAppPicker;

  /// Config tersimpan, atau `null` kalau user belum pernah memilih aplikasi.
  Future<FocusLockConfig?> loadConfig();

  /// Membaca ulang status izin dari platform, tanpa membuka picker atau
  /// memasang shield. Dipakai saat layar pemilihan dibuka atau dilanjutkan
  /// setelah user kembali dari Pengaturan.
  Future<String> requestAuthorization();

  /// Meminta otorisasi lalu memilih aplikasi.
  ///
  /// Di iOS: buka `FamilyActivityPicker`, hasilnya [FocusLockConfig] baru, dan
  /// `null` di dalamnya kalau user membatalkan.
  /// Di Android: tidak ada yang dibuka native, hasilnya menandai bahwa UI harus
  /// membuka layar pemilihan.
  Future<FocusLockPickOutcome> pickApps();

  /// Aplikasi terpasang yang bisa dipilih user. Hanya jalan di Android.
  Future<List<FocusLockApp>> listInstalledApps();

  /// Menyimpan pilihan dari layar pemilihan Flutter dan mengembalikan config
  /// barunya. Hanya dipakai di Android.
  Future<FocusLockConfig> savePickedApps(List<String> packages);

  /// Membuka layar Pengaturan Android untuk izin yang belum diberikan. Hanya
  /// dipakai di Android; iOS meminta izinnya sendiri lewat picker sistem.
  Future<void> openPermissionSettings(FocusLockPermissionSettings settings);

  /// Memasang shield memakai [config] yang sudah tersimpan.
  Future<void> apply(FocusLockConfig config);

  /// Melepas seluruh shield.
  Future<void> release();

  /// Membaca state shield dari platform.
  Future<FocusLockStatus> status();
}
