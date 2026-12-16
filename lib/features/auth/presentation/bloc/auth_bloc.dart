import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/storage/qurafy_in_memory_cache_manager.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../haid/presentation/bloc/haid_cubit.dart';
import '../../domain/usecases/check_auth_status_use_case.dart';
import '../../domain/usecases/get_current_user_use_case.dart';
import '../../domain/usecases/logout_use_case.dart';
import '../../domain/usecases/sign_in_with_google_use_case.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Singleton: satu instance `AuthBloc` dipakai di seluruh app (root provider di
/// `main.dart` sekaligus sumber kebenaran state autentikasi bagi `AppRouter`),
/// supaya `authUserKey` membaca state dari instance yang sama dengan provider.
@singleton
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final CheckAuthStatusUseCase _checkAuthStatus;
  final GetCurrentUserUseCase _getCurrentUser;
  final SignInWithGoogleUseCase _signInWithGoogle;
  final LogoutUseCase _logout;
  final QurafyInMemoryCacheManager _cache;

  AuthBloc(
    this._checkAuthStatus,
    this._getCurrentUser,
    this._signInWithGoogle,
    this._logout,
    this._cache,
  ) : super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthGoogleSignInRequested>(_onAuthGoogleSignInRequested);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final isAuthResult = await _checkAuthStatus(const NoParams());

    await isAuthResult.fold((failure) async => _endSession(emit), (
      isAuth,
    ) async {
      if (!isAuth) {
        _endSession(emit);
        return;
      }

      final userResult = await _getCurrentUser(const NoParams());
      userResult.fold((failure) => _endSession(emit), (user) {
        if (user != null) {
          emit(Authenticated(user: user));
        } else {
          _endSession(emit);
        }
      });
    });
  }

  Future<void> _onAuthGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _signInWithGoogle(const NoParams());
    result.fold(
      (failure) =>
          emit(AuthFailureState(message: failure.message, code: failure.code)),
      (user) => emit(Authenticated(user: user)),
    );
  }

  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    await _logout(const NoParams());
    _endSession(emit);
  }

  /// Ends a session and drops every in-memory cache entry.
  ///
  /// Cache keys are not scoped per user, so leaving them behind lets the next
  /// account on the same device read the previous account's analytics, saved
  /// verses, and calendar responses until the TTL expires.
  void _endSession(Emitter<AuthState> emit) {
    _cache.clear();
    if (getIt.isRegistered<HaidCubit>()) {
      getIt<HaidCubit>().reset();
    }
    emit(const Unauthenticated());
  }
}
