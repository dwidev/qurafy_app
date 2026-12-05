import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/localization/app_language.dart';
import 'package:qurafy_app/core/network/api_error_messages.dart';

void main() {
  group('apiErrorMessage', () {
    test('kode dikenal memakai pesan Indonesia khusus kode itu', () {
      expect(
        apiErrorMessage(code: 'GROUP_FULL', language: AppLanguage.id),
        'Grup ini sudah penuh.',
      );
    });

    test('kode tak dikenal jatuh ke pesan per status', () {
      expect(
        apiErrorMessage(
          code: 'SOMETHING_NEW',
          statusCode: 404,
          language: AppLanguage.id,
        ),
        'Data yang dicari tidak ditemukan.',
      );
    });

    test('tanpa kode dan status tak dikenal memakai pesan umum', () {
      expect(
        apiErrorMessage(
          code: 'SOMETHING_NEW',
          statusCode: 418,
          language: AppLanguage.id,
        ),
        'Mohon maaf, terjadi kesalahan server. Coba lagi.',
      );
    });

    test('tidak pernah mengembalikan pesan mentah server', () {
      for (final code in ['', 'INTERNAL_ERROR', 'UNKNOWN']) {
        final message = apiErrorMessage(code: code, statusCode: 500);
        expect(message, isNot(contains('error')));
      }
    });
  });
}
