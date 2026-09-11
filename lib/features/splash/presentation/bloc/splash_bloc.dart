import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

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

  SplashBloc(
    this._getQuranMetadata,
    this._checkAuthStatus,
    this._getCurrentUser,
  ) : super(const SplashInitial()) {
    on<SplashAppStarted>(_onSplashAppStarted);
  }

  Future<void> _onSplashAppStarted(
    SplashAppStarted event,
    Emitter<SplashState> emit,
  ) async {
    emit(const SplashLoading());

    // 1. Prefetch Quran master metadata in parallel
    _getQuranMetadata(const NoParams()).ignore();

    // 2. Check Auth status & retrieve user profile
    final authResult = await _checkAuthStatus(const NoParams());

    await authResult.fold(
      (failure) async => emit(const SplashUnauthenticated()),
      (isAuthenticated) async {
        if (!isAuthenticated) {
          emit(const SplashUnauthenticated());
          return;
        }

        final userResult = await _getCurrentUser(const NoParams());
        userResult.fold((failure) => emit(const SplashUnauthenticated()), (
          user,
        ) {
          if (user != null) {
            emit(SplashAuthenticated(user));
          } else {
            emit(const SplashUnauthenticated());
          }
        });
      },
    );
  }
}
