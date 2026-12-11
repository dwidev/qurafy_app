import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/storage/secure_storage_service.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/domain/usecases/check_auth_status_use_case.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/features/quran/domain/entities/quran_metadata.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_quran_metadata_use_case.dart';
import 'package:qurafy_app/features/splash/presentation/bloc/splash_bloc.dart';
import 'package:qurafy_app/features/splash/presentation/bloc/splash_event.dart';
import 'package:qurafy_app/features/splash/presentation/bloc/splash_state.dart';

class MockGetQuranMetadataUseCase extends Mock
    implements GetQuranMetadataUseCase {}

class MockCheckAuthStatusUseCase extends Mock
    implements CheckAuthStatusUseCase {}

class MockGetCurrentUserUseCase extends Mock implements GetCurrentUserUseCase {}

class MockSecureStorageService extends Mock implements SecureStorageService {}

void main() {
  late MockGetQuranMetadataUseCase mockGetQuranMetadata;
  late MockCheckAuthStatusUseCase mockCheckAuthStatus;
  late MockGetCurrentUserUseCase mockGetCurrentUser;
  late MockSecureStorageService mockSecureStorage;
  late SplashBloc splashBloc;

  setUp(() {
    mockGetQuranMetadata = MockGetQuranMetadataUseCase();
    mockCheckAuthStatus = MockCheckAuthStatusUseCase();
    mockGetCurrentUser = MockGetCurrentUserUseCase();
    mockSecureStorage = MockSecureStorageService();
    when(() => mockSecureStorage.clearTokens()).thenAnswer((_) async {});

    when(() => mockGetQuranMetadata(const NoParams())).thenAnswer(
      (_) async => const Right(
        QuranMetadata(
          totalVerses: 6236,
          totalPages: 604,
          totalJuz: 30,
          totalSurahs: 114,
          juzList: [],
          surahList: [],
        ),
      ),
    );

    splashBloc = SplashBloc(
      mockGetQuranMetadata,
      mockCheckAuthStatus,
      mockGetCurrentUser,
      mockSecureStorage,
    );
  });

  tearDown(() {
    splashBloc.close();
  });

  const testUser = User(
    id: 'user-1',
    firebaseUid: 'fb-uid-1',
    name: 'Fahmi',
    email: 'fahmi@example.com',
  );

  group('SplashBloc', () {
    test('initial state is SplashInitial', () {
      expect(splashBloc.state, const SplashInitial());
    });

    blocTest<SplashBloc, SplashState>(
      'emits [SplashLoading, SplashAuthenticated] when user is authenticated and found',
      build: () {
        when(() => mockCheckAuthStatus(const NoParams()))
            .thenAnswer((_) async => const Right(true));
        when(() => mockGetCurrentUser(const NoParams()))
            .thenAnswer((_) async => const Right(testUser));
        return splashBloc;
      },
      act: (bloc) => bloc.add(const SplashAppStarted()),
      expect: () => [
        const SplashLoading(),
        const SplashAuthenticated(testUser),
      ],
    );

    blocTest<SplashBloc, SplashState>(
      'emits [SplashLoading, SplashUnauthenticated] when user is not authenticated',
      build: () {
        when(() => mockCheckAuthStatus(const NoParams()))
            .thenAnswer((_) async => const Right(false));
        return splashBloc;
      },
      act: (bloc) => bloc.add(const SplashAppStarted()),
      expect: () => [const SplashLoading(), const SplashUnauthenticated()],
    );

    blocTest<SplashBloc, SplashState>(
      'emits [SplashLoading, SplashUnauthenticated] when auth check fails',
      build: () {
        when(
          () => mockCheckAuthStatus(const NoParams()),
        ).thenAnswer((_) async => const Left(ServerFailure(message: 'Error')));
        return splashBloc;
      },
      act: (bloc) => bloc.add(const SplashAppStarted()),
      expect: () => [const SplashLoading(), const SplashUnauthenticated()],
    );
  });
  test(
    'kegagalan secure storage membersihkan sesi lalu menuju login',
    () async {
      when(() => mockCheckAuthStatus(const NoParams()))
          .thenThrow(Exception('secure storage rusak'));

      final states = <SplashState>[];
      final done = splashBloc.stream
          .take(2)
          .toList()
          .then((value) => states.addAll(value));
      splashBloc.add(const SplashAppStarted());
      await done;

      expect(states.last, const SplashUnauthenticated());
      verify(() => mockSecureStorage.clearTokens()).called(1);
    },
  );

  test('profil lokal gagal dibaca tetap berakhir di login', () async {
    when(() => mockCheckAuthStatus(const NoParams()))
        .thenAnswer((_) async => const Right(true));
    when(() => mockGetCurrentUser(const NoParams()))
        .thenThrow(Exception('prefs rusak'));

    final states = <SplashState>[];
    final done = splashBloc.stream
        .take(2)
        .toList()
        .then((value) => states.addAll(value));
    splashBloc.add(const SplashAppStarted());
    await done;

    expect(states.last, const SplashUnauthenticated());
  });

  test(
    'jaringan mati dengan token tersimpan tetap selesai memakai data lokal',
    () async {
      when(() => mockCheckAuthStatus(const NoParams()))
          .thenAnswer((_) async => const Right(true));
      when(() => mockGetCurrentUser(const NoParams()))
          .thenAnswer((_) async => const Right(testUser));
      // Metadata Quran gagal karena offline; tidak boleh menahan splash.
      when(
        () => mockGetQuranMetadata(const NoParams()),
      ).thenAnswer((_) async => const Left(NetworkFailure(message: 'offline')));

      final states = <SplashState>[];
      final done = splashBloc.stream
          .take(2)
          .toList()
          .then((value) => states.addAll(value));
      splashBloc.add(const SplashAppStarted());
      await done;

      expect(states.last, const SplashAuthenticated(testUser));
    },
  );

  test(
    'pemeriksaan sesi yang menggantung berakhir di login karena timeout',
    () async {
      final hanging = Completer<Either<Failure, bool>>();
      when(() => mockCheckAuthStatus(const NoParams()))
          .thenAnswer((_) => hanging.future);

      final timedBloc = SplashBloc(
        mockGetQuranMetadata,
        mockCheckAuthStatus,
        mockGetCurrentUser,
        mockSecureStorage,
        startupTimeout: const Duration(milliseconds: 30),
      );
      addTearDown(timedBloc.close);

      final states = <SplashState>[];
      final done = timedBloc.stream
          .take(2)
          .toList()
          .then((value) => states.addAll(value));
      timedBloc.add(const SplashAppStarted());
      await done;

      expect(states, [const SplashLoading(), const SplashUnauthenticated()]);
      verifyNever(() => mockSecureStorage.clearTokens());
    },
  );
}
