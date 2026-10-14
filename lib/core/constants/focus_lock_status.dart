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
/// Kedua izin di fitur ini hanya bisa dinyalakan dari layar Pengaturan Android,
/// tidak ada dialog izin untuknya.
enum FocusLockPermissionSettings { overlay, dnd }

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
      return isAndroid ? 'Perlu izin overlay.' : null;
  }

  return null;
}

/// Kalimat status kunci saat izinnya sudah lengkap.
///
/// Dipisah dari [focusLockPermissionCopy] karena dua platform menghitung
/// "siap mengunci" dari hal yang berbeda: iOS dari daftar aplikasi yang
/// tersimpan, Android dari izin overlay yang sudah dipegang — mode kunci
/// menyeluruh tidak punya daftar apa pun untuk diperiksa.
String focusLockReadyCopy({
  required bool isAndroid,
  required bool isShieldActive,
  required bool isSelectionValid,
  required bool hasSelection,
  required int blockedCount,
}) {
  if (isAndroid) {
    return isShieldActive
        ? 'Aplikasi lain dikunci selama sesi baca berlangsung.'
        : 'Aplikasi lain akan dikunci saat sesi baca dimulai.';
  }

  if (!isSelectionValid) return 'Pilihan sebelumnya tidak valid lagi.';
  if (!hasSelection) return 'Belum ada aplikasi dipilih.';

  return isShieldActive
      ? '$blockedCount aplikasi terkunci.'
      : '$blockedCount aplikasi siap dikunci saat sesi dimulai.';
}

/// Kalimat status Jangan Ganggu untuk baris DND di kartu Kunci Aplikasi.
///
/// Dua keadaan dibedakan, bukan satu: izin yang belum ada dan rule yang belum
/// menyala terlihat sama di layar kalau kalimatnya cuma satu, padahal yang
/// pertama menuntut user membuka Pengaturan dan yang kedua tidak butuh apa pun
/// darinya.
///
/// Nada netral untuk izin yang belum ada, sama seperti [focusLockPermissionCopy]:
/// izin yang belum diberikan bukan kesalahan user, dan aturan desain melarang
/// merah di luar aksi utama.
String focusLockDndCopy({
  required bool isDndGranted,
  required bool isDndActive,
}) {
  if (!isDndGranted) return 'Perlu izin Jangan Ganggu.';
  if (!isDndActive) {
    return 'Notifikasi akan disenyapkan saat sesi baca dimulai.';
  }

  return 'Notifikasi disenyapkan selama sesi baca.';
}

/// Benar kalau kuncinya sudah siap dipasang.
///
/// Di Android itu berarti izin overlay sudah ada. Di iOS artinya ada pilihan
/// aplikasi tersimpan, karena `FamilyActivityPicker` milik sistem yang meminta
/// izinnya.
bool focusLockIsArmed({
  required bool isAndroid,
  required String authStatus,
  required bool hasSelection,
}) {
  if (isAndroid) return authStatus == FocusLockAuthStatus.approved;

  return hasSelection;
}
