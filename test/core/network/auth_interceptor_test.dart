import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/monitoring/alice_service.dart';
import 'package:qurafy_app/core/network/auth_interceptor.dart';
import 'package:qurafy_app/core/session/session_expiry_notifier.dart';
import 'package:qurafy_app/core/storage/secure_storage_service.dart';

/// Sesi hanya boleh diakhiri ketika server menolak refresh token. Kegagalan
/// jaringan atau 5xx tidak boleh membuat pengguna terlempar ke layar masuk.
void main() {
  group('AuthInterceptor refresh', () {
    late _FakeStorage storage;
    late SessionExpiryNotifier expiry;

    setUp(() {
      storage = _FakeStorage();
      expiry = SessionExpiryNotifier();
    });

    test('refresh 5xx tidak menghapus token dan tidak memicu logout', () async {
      // Request pertama 401 (memicu refresh), refresh-nya sendiri 500.
      final dio = _dioWith(_FakeAdapter((_) => _jsonResponse(401, {})));
      final interceptor = AuthInterceptor(
        storage,
        AliceService(),
        _dioWith(_FakeAdapter((_) => _jsonResponse(500, {}))),
        expiry,
      );
      dio.interceptors.add(interceptor);

      await expectLater(dio.get<void>('/anything'), throwsA(anything));

      expect(storage.cleared, isFalse);
      expect(storage.refreshToken, 'refresh-token');
    });

    test('refresh ditolak 401 menghapus token dan memberi tahu app', () async {
      final dio = _dioWith(_FakeAdapter((_) => _jsonResponse(401, {})));
      final interceptor = AuthInterceptor(
        storage,
        AliceService(),
        _dioWith(_FakeAdapter((_) => _jsonResponse(401, {}))),
        expiry,
      );
      dio.interceptors.add(interceptor);

      var notified = false;
      final subscription = expiry.onExpired.listen((_) => notified = true);

      await expectLater(dio.get<void>('/anything'), throwsA(anything));
      await Future<void>.delayed(Duration.zero);

      expect(storage.cleared, isTrue);
      expect(notified, isTrue);

      await subscription.cancel();
    });
  });
}

Dio _dioWith(HttpClientAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
  dio.httpClientAdapter = adapter;
  return dio;
}

ResponseBody _jsonResponse(int statusCode, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

class _FakeStorage extends SecureStorageService {
  _FakeStorage() : super(const FlutterSecureStorage());

  bool cleared = false;
  String? refreshToken = 'refresh-token';
  String? accessToken = 'expired-access-token';

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    int? expiresIn,
  }) async {}

  @override
  Future<void> clearTokens() async {
    cleared = true;
    refreshToken = null;
    accessToken = null;
  }
}
