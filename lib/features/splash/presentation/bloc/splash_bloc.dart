import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/usecases/check_auth_status_use_case.dart';
import '../../../auth/domain/usecases/get_current_user_use_case.dart';
import '../../../quran/domain/usecases/get_quran_metadata_use_case.dart';
import 'splash_event.dart';
import 'splash_state.dart';

@injectable
class SplashBloc extends Bloc<SplashEvent, SplashState> {
  final GetQuranMetadataUseCase _getQuranMetadata;
  final CheckAuthStatusUseCase _checkAuthStatus;
  final GetCurrentUserUseCase _getCurrentUser;
  final SecureStorageService _secureStorage;
  final Duration startupTimeout;

  SplashBloc(
    this._getQuranMetadata,
    this._checkAuthStatus,
    this._getCurrentUser,
    this._secureStorage, {
    @ignoreParam this.startupTimeout = defaultStartupTimeout,
  }) : super(const SplashInitial()) {
    on<SplashAppStarted>(_onSplashAppStarted);
  }

  /// Batas total pemeriksaan sesi. Splash harus selalu berakhir, termasuk bila
  /// secure storage atau platform channel tidak pernah menjawab.
  static const defaultStartupTimeout = Duration(seconds: 8);

  Future<void> _onSplashAppStarted(
    SplashAppStarted event,
    Emitter<SplashState> emit,
  ) async {
    emit(const SplashLoading());

    // 1. Prefetch Quran master metadata in parallel
    _getQuranMetadata(const NoParams()).ignore();

    final deadline = DateTime.now().add(startupTimeout);

    // 2. Check Auth status. Kegagalan apa pun berakhir di login; sesi yang
    // rusak di secure storage dibersihkan supaya login berikutnya bisa menulis.
    final bool isAuthenticated;
    try {
      final authResult = await _checkAuthStatus(const NoParams())
          .timeout(_remaining(deadline));
      isAuthenticated = authResult.getOrElse((_) => false);
    } on TimeoutException {
      emit(const SplashUnauthenticated());
      return;
    } catch (_) {
      await _clearStoredSession();
      emit(const SplashUnauthenticated());
      return;
    }

    if (!isAuthenticated) {
      emit(const SplashUnauthenticated());
      return;
    }

    // 3. Profil dibaca dari data lokal, jadi tidak menunggu jaringan.
    try {
      final userResult = await _getCurrentUser(const NoParams())
          .timeout(_remaining(deadline));
      final user = userResult.getOrElse((_) => null);
      emit(
        user == null
            ? const SplashUnauthenticated()
            : SplashAuthenticated(user),
      );
    } on TimeoutException {
      emit(const SplashUnauthenticated());
    } catch (_) {
      emit(const SplashUnauthenticated());
    }
  }

  Duration _remaining(DateTime deadline) {
    final left = deadline.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Sesi rusak tidak bisa dipakai lagi; hapus supaya login baru tidak
  /// menabrak token yang sama. Kegagalan hapus tidak boleh menggantung splash.
  Future<void> _clearStoredSession() async {
    try {
      await _secureStorage.clearTokens();
    } catch (_) {
      // Biarkan login tetap terbuka.
    }
  }
}
