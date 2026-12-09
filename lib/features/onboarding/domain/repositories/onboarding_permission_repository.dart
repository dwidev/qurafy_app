import '../entities/onboarding_permission_status.dart';

/// Kontrak pemeriksaan dan permintaan izin perangkat saat onboarding.
///
/// Lapisan domain hanya mengenal status abstrak [OnboardingPermissionStatus]
/// tanpa bergantung pada plugin platform (`geolocator`, `permission_handler`).
abstract class OnboardingPermissionRepository {
  /// Membaca status izin lokasi terkini tanpa membuka dialog sistem.
  Future<OnboardingPermissionStatus> checkLocationStatus();

  /// Meminta izin lokasi dan mengembalikan status akhirnya.
  Future<OnboardingPermissionStatus> requestLocation();

  /// Membaca status izin notifikasi terkini tanpa membuka dialog sistem.
  Future<OnboardingPermissionStatus> checkNotificationStatus();

  /// Meminta izin notifikasi dan mengembalikan status akhirnya.
  Future<OnboardingPermissionStatus> requestNotification();

  /// Membuka halaman pengaturan aplikasi di sistem operasi.
  Future<bool> openSystemSettings();
}
