/// Status otorisasi Screen Time yang dilaporkan sisi iOS.
///
/// Nilai string di kelas ini adalah kontrak dengan native, bukan pilihan
/// bebas: `FocusLockService` mengembalikannya apa adanya dan MethodChannel
/// iOS memakai string yang sama.
class FocusLockAuthStatus {
  const FocusLockAuthStatus._();

  static const String approved = 'approved';
  static const String denied = 'denied';
  static const String notDetermined = 'notDetermined';

  /// Perangkat atau OS tidak mendukung shield (Android, atau iOS di bawah 16).
  static const String unsupported = 'unsupported';
}
