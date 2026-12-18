import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/utils/obfuscated_account_id.dart';

void main() {
  test('deterministik, 32 karakter, dan bukan identitas asli', () {
    final first = obfuscatedAccountIdFor('user-1@example.com');
    final second = obfuscatedAccountIdFor('user-1@example.com');

    expect(first, second);
    expect(first, hasLength(32));
    expect(first, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(first, isNot(contains('user-1')));
  });

  test('iOS appAccountToken berbentuk UUID dari 32 hex yang sama', () {
    for (final userId in ['user-1', 'user-1@example.com', 'abc']) {
      final hex = obfuscatedAccountIdFor(userId);
      final token = iosAppAccountTokenFor(userId);
      expect(
        token,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(token.replaceAll('-', ''), hex);
    }
  });

  test('applicationUserName memilih format sesuai platform', () {
    expect(
      purchaseApplicationUserNameFor('user-1', platform: TargetPlatform.iOS),
      iosAppAccountTokenFor('user-1'),
    );
    expect(
      purchaseApplicationUserNameFor(
        'user-1',
        platform: TargetPlatform.android,
      ),
      obfuscatedAccountIdFor('user-1'),
    );
  });

  test('akun berbeda menghasilkan id berbeda', () {
    expect(
      obfuscatedAccountIdFor('user-1'),
      isNot(obfuscatedAccountIdFor('user-2')),
    );
  });
}
