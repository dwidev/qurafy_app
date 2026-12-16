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
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOnboardingRepository implements OnboardingProfileRepository {
  bool done = false;
  int markCalls = 0;

  @override
  Future<bool> isProfileOnboardingDone() async => done;

  @override
  Future<void> markProfileOnboardingDone() async {
    markCalls++;
    done = true;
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
  bool done = false;

  @override
  Future<bool> readDone() async => done;

  @override
  Future<void> writeDone() async {
    done = true;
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
      IsOnboardingProfileDoneUseCase(onboardingRepository),
      MarkOnboardingProfileDoneUseCase(onboardingRepository),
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

      onboardingRepository.done = true;

      expect(await cubit.checkIsDone(), isTrue);
      expect(cubit.state.isDone, isTrue);
    });

    test('skipOnboarding menandai selesai lewat usecase', () async {
      await cubit.skipOnboarding();

      expect(onboardingRepository.markCalls, 1);
      expect(onboardingRepository.done, isTrue);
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

        expect(onboardingRepository.done, isTrue);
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

      expect(await dataSource.readDone(), isFalse);

      await dataSource.writeDone();

      expect(await dataSource.readDone(), isTrue);
      expect(
        prefs.getBool(OnboardingProfileLocalDataSourceImpl.doneKey),
        isTrue,
      );
    });

    test('repository meneruskan baca tulis flag ke datasource', () async {
      final dataSource = _TestLocalDataSource();
      final repository = OnboardingProfileRepositoryImpl(dataSource);

      expect(await repository.isProfileOnboardingDone(), isFalse);
      await repository.markProfileOnboardingDone();
      expect(await repository.isProfileOnboardingDone(), isTrue);
    });
  });
}
