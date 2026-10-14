import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/constants/focus_lock_status.dart';

void main() {
  group('focusLockPermissionCopy', () {
    test('Android menjelaskan izin overlay, bukan dua izin', () {
      expect(
        focusLockPermissionCopy(
          FocusLockAuthStatus.notDetermined,
          isAndroid: true,
        ),
        'Perlu izin overlay.',
      );
      expect(
        focusLockPermissionCopy(FocusLockAuthStatus.denied, isAndroid: true),
        'Izin dicabut. Aktifkan di Pengaturan Android.',
      );
      expect(
        focusLockPermissionCopy(
          FocusLockAuthStatus.unsupported,
          isAndroid: true,
        ),
        'Perlu Android 8 ke atas.',
      );
    });

    test('iOS mengembalikan null saat izin diminta picker sistem', () {
      // `FamilyActivityPicker` milik sistem yang meminta izinnya, jadi belum
      // ada yang perlu diberitahukan ke user di titik ini.
      expect(
        focusLockPermissionCopy(
          FocusLockAuthStatus.notDetermined,
          isAndroid: false,
        ),
        isNull,
      );
      expect(
        focusLockPermissionCopy(FocusLockAuthStatus.denied, isAndroid: false),
        'Izin Screen Time ditolak. Aktifkan di Pengaturan iOS.',
      );
      expect(
        focusLockPermissionCopy(
          FocusLockAuthStatus.unsupported,
          isAndroid: false,
        ),
        'Perlu iOS 16 ke atas.',
      );
    });

    test('null saat izin sudah lengkap di kedua platform', () {
      expect(
        focusLockPermissionCopy(FocusLockAuthStatus.approved, isAndroid: true),
        isNull,
      );
      expect(
        focusLockPermissionCopy(FocusLockAuthStatus.approved, isAndroid: false),
        isNull,
      );
    });
  });

  group('focusLockReadyCopy', () {
    test('Android tidak menyebut jumlah aplikasi', () {
      // Mode kunci menyeluruh tidak punya daftar aplikasi untuk dihitung.
      expect(
        focusLockReadyCopy(
          isAndroid: true,
          isShieldActive: false,
          isSelectionValid: true,
          hasSelection: false,
          blockedCount: 0,
        ),
        'Aplikasi lain akan dikunci saat sesi baca dimulai.',
      );
      expect(
        focusLockReadyCopy(
          isAndroid: true,
          isShieldActive: true,
          isSelectionValid: true,
          hasSelection: false,
          blockedCount: 0,
        ),
        'Aplikasi lain dikunci selama sesi baca berlangsung.',
      );
    });

    test('iOS membedakan pilihan kosong, tidak valid, dan siap', () {
      expect(
        focusLockReadyCopy(
          isAndroid: false,
          isShieldActive: false,
          isSelectionValid: true,
          hasSelection: false,
          blockedCount: 0,
        ),
        'Belum ada aplikasi dipilih.',
      );
      expect(
        focusLockReadyCopy(
          isAndroid: false,
          isShieldActive: false,
          isSelectionValid: false,
          hasSelection: true,
          blockedCount: 2,
        ),
        'Pilihan sebelumnya tidak valid lagi.',
      );
      expect(
        focusLockReadyCopy(
          isAndroid: false,
          isShieldActive: false,
          isSelectionValid: true,
          hasSelection: true,
          blockedCount: 2,
        ),
        '2 aplikasi siap dikunci saat sesi dimulai.',
      );
    });
  });

  group('focusLockIsArmed', () {
    test('Android siap kalau izin overlay sudah ada', () {
      expect(
        focusLockIsArmed(
          isAndroid: true,
          authStatus: FocusLockAuthStatus.approved,
          hasSelection: false,
        ),
        isTrue,
      );
      expect(
        focusLockIsArmed(
          isAndroid: true,
          authStatus: FocusLockAuthStatus.notDetermined,
          hasSelection: true,
        ),
        isFalse,
      );
    });

    test('iOS siap kalau ada pilihan aplikasi tersimpan', () {
      expect(
        focusLockIsArmed(
          isAndroid: false,
          authStatus: FocusLockAuthStatus.notDetermined,
          hasSelection: true,
        ),
        isTrue,
      );
      expect(
        focusLockIsArmed(
          isAndroid: false,
          authStatus: FocusLockAuthStatus.approved,
          hasSelection: false,
        ),
        isFalse,
      );
    });
  });
}
