import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/basic_auth_interceptor.dart';

class MockRequestInterceptorHandler extends Mock
    implements RequestInterceptorHandler {}

void main() {
  late BasicAuthInterceptor interceptor;

  setUp(() {
    interceptor = BasicAuthInterceptor();
  });

  group('BasicAuthInterceptor', () {
    test('onRequest sets Content-Type, Accept, and X-Basic-Auth headers', () {
      final handler = MockRequestInterceptorHandler();
      final options = RequestOptions(path: '/api/v1/test');

      interceptor.onRequest(options, handler);

      expect(options.headers['Content-Type'], 'application/json');
      expect(options.headers['Accept'], 'application/json');
      expect(options.headers['X-Basic-Auth'], isNotEmpty);
      expect(
        (options.headers['X-Basic-Auth'] as String).startsWith('Basic '),
        isTrue,
      );
      verify(() => handler.next(options)).called(1);
    });
  });
}
