import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/onboarding/data/repositories/onboarding_profile_repository_impl.dart';
import 'package:qurafy_app/features/onboarding/domain/usecases/is_onboarding_profile_done_use_case.dart';
import 'package:qurafy_app/features/onboarding/domain/usecases/mark_onboarding_profile_done_use_case.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_profile_cubit.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/domain/repositories/settings_repository.dart';
import 'package:qurafy_app/features/settings/domain/usecases/get_settings_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/update_settings_use_case.dart';
import 'package:qurafy_app/features/settings/presentation/cubit/user_profile_cubit.dart';

class _FakeSettingsRepository implements SettingsRepository {
  UserSettings current = const UserSettings();
  final List<UserSettings> updates = [];

  @override
  Future<UserSettings> getSettings() async => current;

  @override
  Future<void> updateSettings(UserSettings settings) async {
    updates.add(settings);
    current = settings;
  }
}

void main() {
  late _FakeSettingsRepository settingsRepository;
  late OnboardingProfileRepositoryImpl onboardingRepository;
  late UserProfileCubit profileCubit;
  late OnboardingProfileCubit cubit;

  setUp(() {
    settingsRepository = _FakeSettingsRepository();
    onboardingRepository = OnboardingProfileRepositoryImpl(settingsRepository);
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

  group('OnboardingProfileCubit (server flag)', () {
    test('checkIsDone membaca profileOnboardingCompleted dari GET settings',
        () async {
      expect(await cubit.checkIsDone(), isFalse);
      expect(cubit.state.isRequired, isTrue);

      settingsRepository.current = const UserSettings(
        profileOnboardingCompleted: true,
      );

      expect(await cubit.checkIsDone(), isTrue);
      expect(cubit.state.isDone, isTrue);
    });

    test('skipOnboarding mengirim PATCH settings flag true', () async {
      await cubit.skipOnboarding();

      expect(settingsRepository.updates, hasLength(1));
      expect(settingsRepository.current.profileOnboardingCompleted, isTrue);
      expect(cubit.state.isDone, isTrue);
    });

    test('saveProfile mengirim satu PATCH gabungan profil + flag selesai',
        () async {
      await cubit.saveProfile(
        gender: 'female',
        dailyTargetMinutes: 30,
        haidPeriodLengthDays: 8,
      );

      expect(settingsRepository.updates, hasLength(1));
      final saved = settingsRepository.updates.single;
      expect(saved.profileOnboardingCompleted, isTrue);
      expect(saved.gender, 'female');
      expect(saved.dailyTargetMinutes, 30);
      expect(saved.haidEnabled, isTrue);
      expect(saved.periodLengthDays, 8);
      expect(profileCubit.gender, 'female');
      expect(profileCubit.dailyTargetMinutes, 30);
      expect(cubit.state.isDone, isTrue);
      expect(cubit.state.saveError, isNull);
    });

    test('akun berbeda punya status onboarding terpisah di server', () async {
      final akunA = _FakeSettingsRepository();
      final akunB = _FakeSettingsRepository();
      final repoA = OnboardingProfileRepositoryImpl(akunA);
      await MarkOnboardingProfileDoneUseCase(repoA)(const NoParams());

      expect(await repoA.isProfileOnboardingDone(), isTrue);
      expect(
        await OnboardingProfileRepositoryImpl(akunB)
            .isProfileOnboardingDone(),
        isFalse,
      );
    });
  });
}
