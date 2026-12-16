import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/onboarding/data/datasources/onboarding_profile_local_data_source.dart';
import 'package:qurafy_app/features/onboarding/data/repositories/onboarding_profile_repository_impl.dart';
import 'package:qurafy_app/features/onboarding/domain/repositories/onboarding_profile_repository.dart';
import 'package:qurafy_app/features/onboarding/domain/usecases/is_onboarding_profile_done_use_case.dart';
import 'package:qurafy_app/features/onboarding/domain/usecases/mark_onboarding_profile_done_use_case.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_profile_cubit.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/domain/repositories/settings_repository.dart';
import 'package:qurafy_app/features/settings/domain/usecases/get_settings_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/update_settings_use_case.dart';
import 'package:qurafy_app/features/settings/presentation/cubit/user_profile_cubit.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/features/auth/domain/entities/auth_token.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<User?> getCurrentUser() async =>
      const User(id: 'user-1', firebaseUid: 'fb', name: 'A', email: 'a@x');

  @override
  Future<bool> isAuthenticated() async => true;

  @override
  Future<User> signInWithGoogle() => throw UnimplementedError();

  @override
  Future<AuthToken> refreshToken(String refreshToken) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}
}

GetCurrentUserUseCase _currentUser() =>
    GetCurrentUserUseCase(_FakeAuthRepository());

class _FakeOnboardingRepository implements OnboardingProfileRepository {
  final Set<String> doneUserIds = {};
  int markCalls = 0;

  @override
  Future<bool> isProfileOnboardingDone(String userId) async =>
      doneUserIds.contains(userId);

  @override
  Future<void> markProfileOnboardingDone(String userId) async {
    markCalls++;
    doneUserIds.add(userId);
  }
}

class _FakeSettingsRepository implements SettingsRepository {
  UserSettings current = const UserSettings();
  UserSettings? lastUpdated;

  @override
  Future<UserSettings> getSettings() async => current;

  @override
  Future<void> updateSettings(UserSettings settings) async {
    lastUpdated = settings;
    current = settings;
  }
}

class _TestLocalDataSource implements OnboardingProfileLocalDataSource {
  final Set<String> doneUserIds = {};

  @override
  Future<bool> readDone(String userId) async => doneUserIds.contains(userId);

  @override
  Future<void> writeDone(String userId) async {
    doneUserIds.add(userId);
  }
}

void main() {
  late _FakeOnboardingRepository onboardingRepository;
  late _FakeSettingsRepository settingsRepository;
  late UserProfileCubit profileCubit;
  late OnboardingProfileCubit cubit;

  setUp(() {
    onboardingRepository = _FakeOnboardingRepository();
    settingsRepository = _FakeSettingsRepository();
    profileCubit = UserProfileCubit(
      GetSettingsUseCase(settingsRepository),
      UpdateSettingsUseCase(settingsRepository),
    );
    cubit = OnboardingProfileCubit(
      IsOnboardingProfileDoneUseCase(onboardingRepository, _currentUser()),
      MarkOnboardingProfileDoneUseCase(onboardingRepository, _currentUser()),
      profileCubit,
    );
  });

  tearDown(() async {
    await cubit.close();
    await profileCubit.close();
  });

  group('OnboardingProfileCubit', () {
    test('checkIsDone meminta onboarding sampai flag selesai', () async {
      expect(await cubit.checkIsDone(), isFalse);
      expect(cubit.state.isRequired, isTrue);

      onboardingRepository.doneUserIds.add('user-1');

      expect(await cubit.checkIsDone(), isTrue);
      expect(cubit.state.isDone, isTrue);
    });

    test('skipOnboarding menandai selesai lewat usecase', () async {
      await cubit.skipOnboarding();

      expect(onboardingRepository.markCalls, 1);
      expect(onboardingRepository.doneUserIds, contains('user-1'));
      expect(cubit.state.isDone, isTrue);
    });

    test(
      'saveProfile menandai selesai lalu menyimpan profil ke server',
      () async {
        await cubit.saveProfile(
          gender: 'female',
          dailyTargetMinutes: 30,
          haidPeriodLengthDays: 8,
        );

        expect(onboardingRepository.doneUserIds, contains('user-1'));
        expect(settingsRepository.lastUpdated?.gender, 'female');
        expect(settingsRepository.lastUpdated?.dailyTargetMinutes, 30);
        expect(settingsRepository.lastUpdated?.haidEnabled, isTrue);
        expect(settingsRepository.lastUpdated?.periodLengthDays, 8);
        expect(profileCubit.gender, 'female');
        expect(profileCubit.dailyTargetMinutes, 30);
        expect(cubit.state.isDone, isTrue);
        expect(cubit.state.saveError, isNull);
      },
    );
  });

  group('OnboardingProfile local data', () {
    test('flag selesai tersimpan di data layer preferensi lokal', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final dataSource = OnboardingProfileLocalDataSourceImpl(
        QurafyPreferenceStore(prefs),
      );

      expect(await dataSource.readDone('user-1'), isFalse);

      await dataSource.writeDone('user-1');

      expect(await dataSource.readDone('user-1'), isTrue);
      expect(
        prefs.getBool(OnboardingProfileLocalDataSourceImpl.doneKeyFor('user-1')),
        isTrue,
      );
      expect(await dataSource.readDone('user-2'), isFalse);
    });

    test('repository meneruskan baca tulis flag ke datasource', () async {
      final dataSource = _TestLocalDataSource();
      final repository = OnboardingProfileRepositoryImpl(dataSource);

      expect(await repository.isProfileOnboardingDone('user-1'), isFalse);
      await repository.markProfileOnboardingDone('user-1');
      expect(await repository.isProfileOnboardingDone('user-1'), isTrue);
      expect(await repository.isProfileOnboardingDone('user-2'), isFalse);
    });
  });
}
