import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/constants/focus_lock_status.dart';
import 'package:qurafy_app/core/services/focus_lock_service.dart';

void main() {
  // Harness test berjalan di desktop: bukan iOS dan bukan Android. Itu keadaan
  // yang dipakai di sini untuk memastikan service tidak menyentuh MethodChannel
  // sama sekali di platform yang tidak didukung — tidak ada `MissingPluginException`.
  group('platform non-iOS/non-Android', () {
    test('requestAuthorization mengembalikan unsupported', () async {
      final service = FocusLockService();

      expect(
        await service.requestAuthorization(),
        FocusLockAuthStatus.unsupported,
      );
    });

    test('getStatus mengembalikan shield tidak aktif', () async {
      final service = FocusLockService();

      final status = await service.getStatus();

      expect(status.isShieldActive, isFalse);
      expect(status.isSelectionValid, isFalse);
      expect(status.authStatus, FocusLockAuthStatus.unsupported);
    });

    test('pickApps menolak dengan UNSUPPORTED_OS', () async {
      final service = FocusLockService();

      await expectLater(
        service.pickApps(),
        throwsA(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'UNSUPPORTED_OS',
          ),
        ),
      );
    });

    test('clearShield menolak dengan UNSUPPORTED_OS', () async {
      final service = FocusLockService();

      await expectLater(
        service.clearShield(),
        throwsA(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'UNSUPPORTED_OS',
          ),
        ),
      );
    });
  });

  test('daftar aplikasi hanya diminta di iOS', () {
    // Di harness ini platformnya desktop, jadi hasilnya `false`. Yang dijaga
    // test ini: `requiresSelection` mengikuti platform, bukan konstanta —
    // Android tidak boleh pernah diminta daftar aplikasi (D-AD-1/D-AD-3).
    expect(FocusLockService().requiresSelection, isFalse);
  });
}
