import 'dart:async';

import 'package:dio/dio.dart';

import '../../features/auth/data/models/auth_token_model.dart';
import '../constants/api_endpoints.dart';
import '../monitoring/alice_service.dart';
import '../session/session_expiry_notifier.dart';
import '../storage/secure_storage_service.dart';
import 'basic_auth_interceptor.dart';
import 'timezone_interceptor.dart';

/// Menambahkan header Authorization, dan menangani 401 dengan refresh token
/// secara *single-flight*.
///
/// Catatan penting soal antrian: kelas ini SENGAJA bukan [QueuedInterceptor].
/// `QueuedInterceptor` men-serialisasi `onError` (handler berikutnya baru jalan
/// setelah handler sebelumnya memanggil next/resolve/reject). Karena refresh
/// di-`await` di dalam `onError`, serialisasi itu terjadi LEBIH DULU sebelum
/// gerbang single-flight sempat melihat request kedua — sehingga setiap request
/// yang kena 401 akan me-refresh sendiri-sendiri (thundering herd). Dengan
/// [Interceptor] biasa, semua `onError` berjalan konkuren dan berbagi gerbang
/// [Completer] yang sama, sehingga `/auth/refresh` dijamin hanya dihit sekali.
class AuthInterceptor extends Interceptor {
  final SecureStorageService _storageService;

  /// Memberi tahu app saat token dibersihkan, supaya layar yang masih terbuka
  /// tidak terus menampilkan UI login-palsu.
  final SessionExpiryNotifier? _sessionExpiry;

  /// Dio terpisah untuk menembak `/auth/refresh` DAN untuk retry request yang
  /// gagal.
  ///
  /// Dio ini TIDAK memakai AuthInterceptor ini, sehingga request retry/refresh
  /// tidak akan masuk kembali ke interceptor ini (mencegah rekursi tak
  /// berujung).
  final Dio _tokenDio;

  /// Gerbang single-flight refresh token.
  ///
  /// Selama refresh berjalan, field ini berisi [Completer] yang belum selesai.
  /// Request lain yang butuh refresh akan menunggu future Completer ini alih-
  /// alih menembak `/auth/refresh` sendiri. Di-reset ke `null` setelah selesai
  /// agar refresh berikutnya bisa berjalan lagi.
  Completer<String?>? _refreshGate;

  AuthInterceptor(
    this._storageService,
    AliceService aliceService, [
    Dio? tokenDio,
    SessionExpiryNotifier? sessionExpiry,
  ]) : _tokenDio = tokenDio ?? _buildDio(aliceService),
       _sessionExpiry = sessionExpiry;

  static Dio _buildDio(AliceService aliceService) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        responseType: ResponseType.json,
      ),
    );
    dio.interceptors.addAll([BasicAuthInterceptor(), TimezoneInterceptor()]);
    aliceService.addInterceptor(dio: dio);
    return dio;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isAuthRoute =
        options.path == ApiEndpoints.authGoogle ||
        options.path == ApiEndpoints.authRefresh;

    if (!isAuthRoute) {
      final gate = _refreshGate;
      await gate?.future;

      final token = await _storageService.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) {
      return handler.next(err);
    }

    if (err.requestOptions.path == ApiEndpoints.authRefresh) {
      return handler.next(err);
    }

    final newAccessToken = await _refreshAccessToken();

    if (newAccessToken == null || newAccessToken.isEmpty) {
      return handler.next(err);
    }

    final requestOptions = err.requestOptions;
    requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';

    try {
      final retryResponse = await _tokenDio.fetch(requestOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (retryErr) {
      return handler.next(retryErr);
    }
  }

  /// Mengembalikan access token baru, atau `null` bila refresh gagal.
  ///
  /// Gerbang single-flight: pemanggil pertama memasang [Completer] dan yang
  /// benar-benar menembak `/auth/refresh`; pemanggil berikutnya yang datang
  /// saat gerbang masih terpasang cukup menunggu future gerbang yang sama.
  Future<String?> _refreshAccessToken() {
    final existing = _refreshGate;
    if (existing != null) {
      return existing.future;
    }

    final gate = Completer<String?>();
    _refreshGate = gate;

    _performRefresh().then(
      (token) {
        if (identical(_refreshGate, gate)) {
          _refreshGate = null;
        }

        if (!gate.isCompleted) {
          gate.complete(token);
        }
      },
      onError: (Object _) {
        if (identical(_refreshGate, gate)) {
          _refreshGate = null;
        }

        if (!gate.isCompleted) {
          gate.complete(null);
        }
      },
    );

    return gate.future;
  }

  /// Bersihkan token lalu beri tahu app.
  ///
  /// Dua langkah ini selalu berpasangan: token yang hilang tanpa pemberitahuan
  /// membuat pengguna tertahan di layar yang setiap aksinya gagal.
  Future<void> _clearSession() async {
    await _storageService.clearTokens();
    _sessionExpiry?.notify();
  }

  Future<String?> _performRefresh() async {
    final refreshToken = await _storageService.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _clearSession();
      return null;
    }

    try {
      final refreshResponse = await _tokenDio.post(
        ApiEndpoints.authRefresh,
        data: {'refreshToken': refreshToken},
      );

      // Hanya penolakan token yang mengakhiri sesi. 5xx berarti server sedang
      // bermasalah, bukan token tidak berlaku: menghapus token di situ membuat
      // pengguna terlempar ke layar masuk karena satu deploy yang gagal.
      if (_rejectsToken(refreshResponse.statusCode)) {
        await _clearSession();
        return null;
      }

      if (refreshResponse.statusCode != 200 || refreshResponse.data == null) {
        return null;
      }

      final raw = refreshResponse.data;
      final Map<String, dynamic> payload = (raw is Map<String, dynamic>)
          ? raw
          : <String, dynamic>{};

      final tokenModel = AuthTokenModel.fromJson(payload);
      if (tokenModel.accessToken.isEmpty) {
        await _clearSession();
        return null;
      }

      await _storageService.saveTokens(
        accessToken: tokenModel.accessToken,
        refreshToken: tokenModel.refreshToken.isNotEmpty
            ? tokenModel.refreshToken
            : refreshToken,
        expiresIn: tokenModel.expiresIn,
      );

      return tokenModel.accessToken;
    } on DioException catch (error) {
      // Error tanpa respons = jaringan putus/timeout. Token belum tentu tidak
      // berlaku, jadi sesi dipertahankan dan request ini saja yang gagal.
      if (_rejectsToken(error.response?.statusCode)) {
        await _clearSession();
      }
      return null;
    } catch (_) {
      // Kegagalan lokal (mis. secure storage tidak terbaca): token tidak bisa
      // dipercaya lagi.
      await _clearSession();
      return null;
    }
  }

  /// 400/401/403 = server menolak refresh token. Selain itu (5xx, tanpa
  /// respons) bukan alasan untuk menghapus sesi.
  bool _rejectsToken(int? statusCode) =>
      statusCode == 400 || statusCode == 401 || statusCode == 403;
}
