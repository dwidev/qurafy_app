import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/errors/error_category.dart';
import 'package:qurafy_app/core/errors/error_sanitizer.dart';
import 'package:qurafy_app/core/network/error/failures.dart';

void main() {
  group('errorCategoryFromCode', () {
    test('kode dari API dianggap kegagalan server', () {
      expect(
        errorCategoryFromCode('KHATAM_PLAN_NOT_FOUND'),
        ErrorCategory.server,
      );
      expect(errorCategoryFromCode(null), ErrorCategory.server);
      expect(errorCategoryFromCode('  '), ErrorCategory.server);
    });

    test('kode klien dipetakan sesuai asalnya', () {
      expect(errorCategoryFromCode('NETWORK_ERROR'), ErrorCategory.network);
      expect(errorCategoryFromCode('cache_error'), ErrorCategory.system);
      expect(errorCategoryFromCode('UNEXPECTED_ERROR'), ErrorCategory.system);
      expect(errorCategoryFromCode('VALIDATION_ERROR'), ErrorCategory.system);
    });
  });

  group('errorCategoryFromFailure', () {
    test('network, server, dan cache jatuh ke kategori yang benar', () {
      expect(
        errorCategoryFromFailure(const NetworkFailure()),
        ErrorCategory.network,
      );
      expect(
        errorCategoryFromFailure(
          const ServerFailure(message: 'x', statusCode: 500),
        ),
        ErrorCategory.server,
      );
      expect(
        errorCategoryFromFailure(const ServerFailure(message: 'x')),
        ErrorCategory.system,
      );
      expect(
        errorCategoryFromFailure(const CacheFailure()),
        ErrorCategory.system,
      );
    });
  });

  group('sanitizeForCrashlytics', () {
    test('membuang header Authorization dan cookie', () {
      const text =
          'GET /me\nAuthorization: Bearer abc.def.ghi\nCookie: sid=123';
      final clean = sanitizeForCrashlytics(text);

      expect(clean, isNot(contains('abc.def.ghi')));
      expect(clean, isNot(contains('sid=123')));
      expect(clean, contains('GET /me'));
    });

    test('membuang token di body JSON dan query string', () {
      const text =
          '{"accessToken":"rahasia","refresh_token":"lain","email":"a@b.co"}';
      final clean = sanitizeForCrashlytics(text);

      expect(clean, isNot(contains('rahasia')));
      expect(clean, isNot(contains('lain')));
      expect(clean, contains('accessToken'));
    });

    test('membuang email dan nomor telepon, sisanya utuh', () {
      const text = 'verifikasi untuk budi.santoso@example.com / 081234567890';
      final clean = sanitizeForCrashlytics(text);

      expect(clean, isNot(contains('budi.santoso@example.com')));
      expect(clean, isNot(contains('081234567890')));
      expect(clean, contains('verifikasi untuk'));
    });

    test('body error tanpa rahasia dikirim apa adanya', () {
      const text = 'PATCH /khatam -> 422 {"code":"KHATAM_PAGE_OUT_OF_RANGE"}';
      expect(sanitizeForCrashlytics(text), text);
    });
  });
}
