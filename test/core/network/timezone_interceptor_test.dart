import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/timezone_interceptor.dart';

class MockRequestInterceptorHandler extends Mock
    implements RequestInterceptorHandler {}

void main() {
  late TimezoneInterceptor interceptor;

  setUp(() {
    interceptor = TimezoneInterceptor();
  });

  group('TimezoneInterceptor', () {
    test('onRequest sets X-Timezone header', () async {
      final handler = MockRequestInterceptorHandler();
      final options = RequestOptions(path: '/api/v1/test');

      await interceptor.onRequest(options, handler);

      expect(options.headers['X-Timezone'], isNotEmpty);
      verify(() => handler.next(options)).called(1);
    });

    // Kontrak §3.20.2 menolak singkatan/offset (`WIB`, `GMT+7`) — nilai yang
    // keluar dari sini harus nama IANA agar `POST /groups` tak kena
    // `422 GROUP_TIMEZONE_INVALID`.
    test('resolveClientTimezone → nama IANA, bukan singkatan/offset', () async {
      final tz = await TimezoneInterceptor.resolveClientTimezone();

      expect(tz, isNotEmpty);
      expect(
        const ['WIB', 'WITA', 'WIT', 'UTC+7', 'GMT+7'],
        isNot(contains(tz)),
        reason: 'harus nama IANA (mis. Asia/Jakarta), bukan singkatan',
      );
      expect(tz.contains('+'), isFalse, reason: 'offset bukan IANA');
      expect(tz.contains(' '), isFalse, reason: 'spasi bukan IANA');
    });
  });
}
