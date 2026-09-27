/// Status otorisasi kunci aplikasi yang dilaporkan sisi native.
///
/// Nilai string di kelas ini adalah kontrak dengan native, bukan pilihan
/// bebas: `FocusLockService` mengembalikannya apa adanya dan kedua
/// MethodChannel (`FocusLockChannel.swift` dan `FocusLockChannel.kt`) memakai
/// string yang sama. Karena itu Android tidak menambah nilai baru meski
/// syarat izinnya berbeda — lihat D-AD-6 di
/// `docs/focus-mode-android-roadmap.md`.
class FocusLockAuthStatus {
  const FocusLockAuthStatus._();

  static const String approved = 'approved';
  static const String denied = 'denied';
  static const String notDetermined = 'notDetermined';

  /// Perangkat atau OS tidak mendukung shield (bukan iOS 16+, atau Android di
  /// bawah 8).
  static const String unsupported = 'unsupported';
}

/// Layar Pengaturan Android yang perlu dibuka user.
///
/// Android memberi izin akses pakai dan izin overlay lewat dua layar berbeda,
/// jadi pintasannya pun dua.
enum FocusLockPermissionSettings { usageAccess, overlay }

/// Kalimat status izin kunci aplikasi untuk ditampilkan ke user.
///
/// Dipakai bersama oleh baris kunci di bottom sheet fokus mode dan oleh kartu
/// status, supaya kalimatnya tidak berbeda antar layar.
///
/// Mengembalikan `null` kalau izin sudah lengkap, atau kalau platformnya
/// menangani sendiri pemberian izin (iOS `notDetermined`: picker sistem yang
/// meminta izinnya, jadi belum ada yang perlu diberitahukan).
String? focusLockPermissionCopy(String authStatus, {required bool isAndroid}) {
  switch (authStatus) {
    case FocusLockAuthStatus.unsupported:
      return isAndroid ? 'Perlu Android 8 ke atas.' : 'Perlu iOS 16 ke atas.';
    case FocusLockAuthStatus.denied:
      return isAndroid
          ? 'Izin dicabut. Aktifkan di Pengaturan Android.'
          : 'Izin Screen Time ditolak. Aktifkan di Pengaturan iOS.';
    case FocusLockAuthStatus.notDetermined:
      return isAndroid ? 'Perlu izin akses pakai & overlay.' : null;
  }

  return null;
}
