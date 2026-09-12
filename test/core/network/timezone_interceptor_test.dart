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
  });
}
