import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/auth/domain/usecases/check_auth_status_use_case.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/features/auth/domain/usecases/logout_use_case.dart';
import 'package:qurafy_app/features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';

class _MockCheckAuthStatus extends Mock implements CheckAuthStatusUseCase {}

class _MockGetCurrentUser extends Mock implements GetCurrentUserUseCase {}

class _MockSignInWithGoogle extends Mock implements SignInWithGoogleUseCase {}

class _MockLogout extends Mock implements LogoutUseCase {}

void main() {
  late _MockCheckAuthStatus checkAuthStatus;
  late _MockGetCurrentUser getCurrentUser;
  late _MockSignInWithGoogle signInWithGoogle;
  late _MockLogout logout;
  late QurafyInMemoryCacheManager cache;
  late AuthBloc bloc;

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    checkAuthStatus = _MockCheckAuthStatus();
    getCurrentUser = _MockGetCurrentUser();
    signInWithGoogle = _MockSignInWithGoogle();
    logout = _MockLogout();
    cache = QurafyInMemoryCacheManager();

    when(() => logout(any())).thenAnswer((_) async => const Right(null));

    bloc = AuthBloc(
      checkAuthStatus,
      getCurrentUser,
      signInWithGoogle,
      logout,
      cache,
    );
  });

  tearDown(() => bloc.close());

  // Cache keys are shared across accounts, so anything left behind after a
  // session ends can be read by the next user on the same device.
  blocTest<AuthBloc, AuthState>(
    'logout clears the in-memory cache before emitting Unauthenticated',
    build: () => bloc,
    seed: () => const Unauthenticated(),
    act: (bloc) async {
      cache.put('analytics:month:12:2026', 'user-a-data');
      bloc.add(const AuthLogoutRequested());
    },
    verify: (_) {
      expect(cache.get<String>('analytics:month:12:2026'), isNull);
      expect(bloc.state, const Unauthenticated());
    },
  );

  blocTest<AuthBloc, AuthState>(
    'a failed session check clears the in-memory cache too',
    build: () {
      when(
        () => checkAuthStatus(const NoParams()),
      ).thenAnswer((_) async => const Left(NetworkFailure(message: 'offline')));
      return bloc;
    },
    seed: () => const Unauthenticated(),
    act: (bloc) async {
      cache.put('saved-verses:list', 'user-a-data');
      bloc.add(const AuthCheckRequested());
    },
    verify: (_) {
      expect(cache.get<String>('saved-verses:list'), isNull);
    },
  );
}
