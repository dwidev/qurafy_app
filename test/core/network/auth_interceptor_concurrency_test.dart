import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/api_endpoints.dart';
import 'package:qurafy_app/core/monitoring/alice_service.dart';
import 'package:qurafy_app/core/network/auth_interceptor.dart';
import 'package:qurafy_app/core/storage/secure_storage_service.dart';

class MockSecureStorageService extends Mock implements SecureStorageService {}

class MockAlice extends Mock implements AliceService {}

/// Adapter palsu yang mensimulasikan backend:
/// - request tanpa token valid -> 401
/// - endpoint refresh -> 200 + token baru
///
/// Setiap hit endpoint refresh dihitung, sehingga kita bisa membuktikan
/// berapa kali refresh betulan ditembak saat banyak request 401 bersamaan.
class FakeBackendAdapter implements HttpClientAdapter {
  int refreshCount = 0;
  int protectedCallCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Beri jeda supaya request benar-benar tumpang-tindih (race window lebar).
    await Future<void>.delayed(const Duration(milliseconds: 10));

    if (options.path == ApiEndpoints.authRefresh) {
      refreshCount++;
      return ResponseBody.fromString(
        '{"data":{"accessToken":"new-access-token",'
        '"refreshToken":"new-refresh-token","expiresIn":900}}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    protectedCallCount++;

    final auth = options.headers['Authorization'] as String?;
    if (auth == 'Bearer new-access-token') {
      return ResponseBody.fromString(
        '{"success":true}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    return ResponseBody.fromString(
      '{"error":"unauthorized"}',
      401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUpAll(() {
    registerFallbackValue(RequestOptions(path: '/test'));
  });

  late MockSecureStorageService mockStorage;
  late MockAlice mockAlice;
  late Dio tokenDio;
  late Dio appDio;
  late FakeBackendAdapter adapter;

  setUp(() {
    mockStorage = MockSecureStorageService();
    mockAlice = MockAlice();

    // Token Dio terpisah (dipakai interceptor untuk menembak /auth/refresh).
    tokenDio = Dio(BaseOptions(baseUrl: 'https://example.com'));

    adapter = FakeBackendAdapter();
    tokenDio.httpClientAdapter = adapter;
    tokenDio.interceptors.clear();

    appDio = Dio(BaseOptions(baseUrl: 'https://example.com'));
    appDio.httpClientAdapter = adapter;
    appDio.interceptors.clear();
    appDio.interceptors.add(AuthInterceptor(mockStorage, mockAlice, tokenDio));

    when(() => mockStorage.getAccessToken())
        .thenAnswer((_) async => 'expired-access-token');
    when(() => mockStorage.getRefreshToken())
        .thenAnswer((_) async => 'valid-refresh-token');
    when(
      () => mockStorage.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
        expiresIn: any(named: 'expiresIn'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockStorage.clearTokens()).thenAnswer((_) async {});
  });

  test('N request 401 bersamaan hanya boleh menembak /auth/refresh 1x '
      '(single-flight refresh)', () async {
    const concurrency = 5;

    final futures = List.generate(
      concurrency,
      (i) => appDio.get<dynamic>('/api/v1/protected/resource-$i'),
    );

    await Future.wait(futures, eagerError: false);

    expect(
      adapter.refreshCount,
      1,
      reason:
          'Refresh token HARUS single-flight: hanya 1 hit ke '
          '/auth/refresh walau ada $concurrency request 401 bersamaan. '
          'Dapat ${adapter.refreshCount} hit berarti tiap request '
          'me-refresh sendiri-sendiri (thundering herd).',
    );
  });
}
