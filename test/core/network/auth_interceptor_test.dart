import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/monitoring/alice_service.dart';
import 'package:qurafy_app/core/network/auth_interceptor.dart';
import 'package:qurafy_app/core/storage/secure_storage_service.dart';

class MockSecureStorageService extends Mock implements SecureStorageService {}

class MockDio extends Mock implements Dio {}

class MockAlice extends Mock implements AliceService {}

class MockRequestInterceptorHandler extends Mock
    implements RequestInterceptorHandler {}

class MockErrorInterceptorHandler extends Mock
    implements ErrorInterceptorHandler {}

void main() {
  late MockSecureStorageService mockStorage;
  late MockDio mockTokenDio;
  late MockAlice mockAlice;
  late AuthInterceptor interceptor;

  setUpAll(() {
    registerFallbackValue(RequestOptions(path: '/test'));
    registerFallbackValue(Options());
    registerFallbackValue(
      Response<dynamic>(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: 200,
      ),
    );
    registerFallbackValue(
      DioException(requestOptions: RequestOptions(path: '/test')),
    );
  });

  setUp(() {
    mockStorage = MockSecureStorageService();
    mockTokenDio = MockDio();
    mockAlice = MockAlice();
    when(() => mockTokenDio.options).thenReturn(BaseOptions());
    when(() => mockStorage.clearTokens()).thenAnswer((_) async {});
    interceptor = AuthInterceptor(mockStorage, mockAlice, mockTokenDio);
  });

  group('AuthInterceptor', () {
    test('onRequest adds Authorization header for protected routes', () async {
      when(() => mockStorage.getAccessToken())
          .thenAnswer((_) async => 'valid-access-token');

      final handler = MockRequestInterceptorHandler();
      final options = RequestOptions(path: '/api/v1/user/profile');

      await interceptor.onRequest(options, handler);

      expect(options.headers['Authorization'], 'Bearer valid-access-token');
      verify(() => handler.next(options)).called(1);
    });

    test(
      'onRequest does not add Authorization header for auth routes',
      () async {
        final handler = MockRequestInterceptorHandler();
        final options = RequestOptions(path: '/api/v1/auth/google');

        await interceptor.onRequest(options, handler);

        expect(options.headers['Authorization'], isNull);
        verify(() => handler.next(options)).called(1);
      },
    );

    test(
      'onError on 401 refreshes token with AuthTokenModel and retries request',
      () async {
        when(() => mockStorage.getRefreshToken())
            .thenAnswer((_) async => 'old-refresh-token');
        when(
          () => mockStorage.saveTokens(
            accessToken: any(named: 'accessToken'),
            refreshToken: any(named: 'refreshToken'),
            expiresIn: any(named: 'expiresIn'),
          ),
        ).thenAnswer((_) async {});

        final refreshResponse = Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: '/api/v1/auth/refresh'),
          statusCode: 200,
          data: {
            'data': {
              'accessToken': 'new-access-token',
              'refreshToken': 'new-refresh-token',
              'expiresIn': 900,
            },
          },
        );

        final retryResponse = Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/v1/tracker/khatam/today'),
          statusCode: 200,
          data: {'success': true},
        );

        when(
          () => mockTokenDio.post<dynamic>(
            '/api/v1/auth/refresh',
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) async => refreshResponse);

        when(() => mockTokenDio.fetch<dynamic>(any()))
            .thenAnswer((_) async => retryResponse);

        final handler = MockErrorInterceptorHandler();
        final err = DioException(
          requestOptions: RequestOptions(path: '/api/v1/tracker/khatam/today'),
          response: Response(
            requestOptions: RequestOptions(
              path: '/api/v1/tracker/khatam/today',
            ),
            statusCode: 401,
          ),
        );

        await interceptor.onError(err, handler);

        verify(
          () => mockStorage.saveTokens(
            accessToken: 'new-access-token',
            refreshToken: 'new-refresh-token',
            expiresIn: 900,
          ),
        ).called(1);

        verify(() => handler.resolve(retryResponse)).called(1);
      },
    );

    test('onError on 401 clears tokens when refresh fails', () async {
      when(() => mockStorage.getRefreshToken())
          .thenAnswer((_) async => 'invalid-refresh-token');

      when(
        () => mockTokenDio.post<dynamic>(
          '/api/v1/auth/refresh',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/api/v1/auth/refresh'),
          response: Response(
            requestOptions: RequestOptions(path: '/api/v1/auth/refresh'),
            statusCode: 401,
          ),
        ),
      );

      final handler = MockErrorInterceptorHandler();
      final err = DioException(
        requestOptions: RequestOptions(path: '/api/v1/tracker/khatam/today'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/tracker/khatam/today'),
          statusCode: 401,
        ),
      );

      await interceptor.onError(err, handler);

      verify(() => mockStorage.clearTokens()).called(1);
      verify(() => handler.next(err)).called(1);
    });
  });
}
