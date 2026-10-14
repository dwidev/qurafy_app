import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/constants/focus_lock_status.dart';
import 'package:qurafy_app/features/focus_lock/data/models/focus_lock_config_model.dart';
import 'package:qurafy_app/features/focus_lock/domain/entities/focus_lock_config.dart';

void main() {
  group('FocusLockConfigModel', () {
    test('memperlakukan selectionBlob sebagai opaque', () {
      // Sengaja bukan base64 yang valid: Dart tidak boleh memvalidasi isinya.
      const opaqueBlob = '!!!bukan-base64-dan-bukan-json!!!';

      final model = FocusLockConfigModel.fromDomain(
        const FocusLockConfig(
          selectionBlob: opaqueBlob,
          authStatus: FocusLockAuthStatus.approved,
          blockedCount: 3,
          updatedAtMillis: 1758931200000,
        ),
      );

      expect(model.toJson()['selectionBlob'], opaqueBlob);
      expect(model.toDomain().selectionBlob, opaqueBlob);
    });

    test('round-trip JSON tidak menghilangkan field', () {
      final model = FocusLockConfigModel.fromJson(<String, dynamic>{
        'selectionBlob': 'QUJD',
        'authStatus': FocusLockAuthStatus.approved,
        'blockedCount': 3,
        'updatedAtMillis': 1758931200000,
      });

      expect(model.toJson(), <String, dynamic>{
        'selectionBlob': 'QUJD',
        'authStatus': FocusLockAuthStatus.approved,
        'blockedCount': 3,
        'updatedAtMillis': 1758931200000,
      });
    });

    test('round-trip lewat domain tidak menghilangkan field', () {
      const config = FocusLockConfig(
        selectionBlob: 'QUJD',
        authStatus: FocusLockAuthStatus.approved,
        blockedCount: 2,
        updatedAtMillis: 1758931200000,
      );

      expect(FocusLockConfigModel.fromDomain(config).toDomain(), config);
    });

    test('menolak JSON yang kehilangan field wajib', () {
      expect(
        () => FocusLockConfigModel.fromJson(<String, dynamic>{
          'selectionBlob': 'QUJD',
        }),
        throwsA(isA<TypeError>()),
      );
    });

    test(
      'config Android lama yang masih membawa blockedPackages tetap terbaca',
      () {
        // Build yang sudah terpasang menyimpan bentuk ini. Field-nya diabaikan,
        // bukan dianggap config rusak — kalau tidak, user kehilangan izin yang
        // sudah dia berikan dan diminta memberikannya ulang.
        final model = FocusLockConfigModel.fromJson(<String, dynamic>{
          'selectionBlob': null,
          'authStatus': FocusLockAuthStatus.approved,
          'blockedCount': 0,
          'updatedAtMillis': 1758931200000,
          'blockedPackages': <String>['com.example.app'],
        });

        expect(model.authStatus, FocusLockAuthStatus.approved);
        expect(model.toJson().containsKey('blockedPackages'), isFalse);
      },
    );
  });

  group('FocusLockConfig', () {
    test('hasSelection hanya benar kalau ada blob dan jumlah aplikasi', () {
      const withSelection = FocusLockConfig(
        selectionBlob: 'QUJD',
        blockedCount: 1,
      );
      const blobOnly = FocusLockConfig(selectionBlob: 'QUJD');
      const countOnly = FocusLockConfig(blockedCount: 3);

      expect(withSelection.hasSelection, isTrue);
      expect(blobOnly.hasSelection, isFalse);
      expect(countOnly.hasSelection, isFalse);
    });
  });
}
