import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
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

  AuthBloc(
    this._checkAuthStatus,
    this._getCurrentUser,
    this._signInWithGoogle,
    this._logout,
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

    await isAuthResult.fold((failure) async => emit(const Unauthenticated()), (
      isAuth,
    ) async {
      if (!isAuth) {
        emit(const Unauthenticated());
        return;
      }

      final userResult = await _getCurrentUser(const NoParams());
      userResult.fold((failure) => emit(const Unauthenticated()), (user) {
        if (user != null) {
          emit(Authenticated(user: user));
        } else {
          emit(const Unauthenticated());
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
    emit(const Unauthenticated());
  }
}
