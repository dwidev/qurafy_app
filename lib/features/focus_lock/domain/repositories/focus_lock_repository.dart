import '../../../../core/constants/focus_lock_status.dart';
import '../entities/focus_lock_config.dart';

abstract class FocusLockRepository {
  /// Benar kalau shield butuh daftar aplikasi tersimpan sebelum bisa dipasang.
  ///
  /// Hanya iOS: `FamilyActivityPicker` milik sistem dan hasilnya disimpan
  /// sebagai selection blob. Android mengunci semua aplikasi lain sekaligus,
  /// jadi tidak ada yang perlu dipilih lebih dulu.
  bool get requiresSelection;

  /// Config tersimpan, atau `null` kalau user belum pernah menyelesaikan
  /// pemilihan aplikasi.
  Future<FocusLockConfig?> loadConfig();

  /// Membuka pemilihan aplikasi milik sistem, lalu menyimpan hasilnya. **Hanya
  /// iOS.**
  ///
  /// Mengembalikan `null` kalau user membatalkan pemilihan — pilihan lama tetap
  /// dipakai. Di Android method ini melempar `PICKER_UNAVAILABLE`: tidak ada
  /// yang bisa dipilih di mode kunci menyeluruh.
  Future<FocusLockConfig?> pickApps();

  /// Membaca ulang status izin dari platform, tanpa memasang shield. Dipakai
  /// saat layar status dibuka atau dilanjutkan setelah user kembali dari
  /// Pengaturan.
  Future<String> requestAuthorization();

  /// Membuka layar Pengaturan Android untuk izin yang belum diberikan. Hanya
  /// dipakai di Android; iOS meminta izinnya sendiri lewat picker sistem.
  Future<void> openPermissionSettings(FocusLockPermissionSettings settings);

  /// Memasang shield.
  ///
  /// Mengembalikan `false` kalau platform butuh daftar aplikasi tersimpan
  /// sementara user belum pernah menyelesaikannya. Android selalu bisa
  /// memasang. Kegagalan memasang yang lain dilempar sebagai
  /// `PlatformException`, bukan dikembalikan sebagai `false`, karena sesi baca
  /// yang berjalan tanpa shield adalah kegagalan fitur.
  Future<bool> apply();

  /// Melepas seluruh shield.
  Future<void> release();

  /// Membaca state shield dari platform.
  Future<FocusLockStatus> status();
}
