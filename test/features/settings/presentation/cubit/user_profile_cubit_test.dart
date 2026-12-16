import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_profile.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/domain/repositories/settings_repository.dart';
import 'package:qurafy_app/features/settings/domain/usecases/get_settings_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/update_settings_use_case.dart';
import 'package:qurafy_app/features/settings/presentation/cubit/user_profile_cubit.dart';

class _FakeSettingsRepository implements SettingsRepository {
  UserSettings current = const UserSettings(
    theme: 'dark',
    language: 'id',
    haidQuranNotice: false,
  );
  bool fail = false;
  int updateCalls = 0;
  UserSettings? lastUpdated;

  @override
  Future<UserSettings> getSettings() async {
    if (fail) throw Exception('network down');
    return current;
  }

  @override
  Future<void> updateSettings(UserSettings settings) async {
    updateCalls++;
    if (fail) throw Exception('network down');
    lastUpdated = settings;
    current = settings;
  }
}

void main() {
  late _FakeSettingsRepository repository;
  late UserProfileCubit cubit;

  setUp(() {
    repository = _FakeSettingsRepository();
    cubit = UserProfileCubit(
      GetSettingsUseCase(repository),
      UpdateSettingsUseCase(repository),
    );
  });

  tearDown(() => cubit.close());

  group('UserProfileCubit', () {
    test('applyFromSettings membaca gender dan target dari state settings', () {
      cubit.applyFromSettings(
        const UserSettings(gender: 'female', dailyTargetMinutes: 30),
      );

      expect(
        cubit.state,
        const UserProfile(gender: 'female', dailyTargetMinutes: 30),
      );
      expect(cubit.gender, 'female');
      expect(cubit.dailyTargetMinutes, 30);
    });

    test('applyFromSettings tidak menimpa dengan respons server kosong', () {
      cubit.applyFromSettings(
        const UserSettings(gender: 'male', dailyTargetMinutes: 45),
      );
      cubit.applyFromSettings(const UserSettings());

      expect(cubit.gender, 'male');
      expect(cubit.dailyTargetMinutes, 45);
    });

    test(
      'saveProfile menyimpan gender dan target lewat usecase settings',
      () async {
        final result = await cubit.saveProfile(
          gender: 'female',
          dailyTargetMinutes: 30,
        );

        expect(result.isRight(), isTrue);
        expect(
          cubit.state,
          const UserProfile(gender: 'female', dailyTargetMinutes: 30),
        );
        expect(repository.updateCalls, 1);
        expect(repository.lastUpdated?.gender, 'female');
        expect(repository.lastUpdated?.dailyTargetMinutes, 30);
        expect(repository.lastUpdated?.haidEnabled, isTrue);
        expect(repository.lastUpdated?.theme, 'dark');
        expect(repository.lastUpdated?.haidQuranNotice, isFalse);
      },
    );

    test('saveProfile dengan gender null menghapus gender di server', () async {
      repository.current = const UserSettings(
        gender: 'male',
        dailyTargetMinutes: 20,
      );

      await cubit.saveProfile(gender: null, dailyTargetMinutes: 40);

      expect(repository.lastUpdated?.gender, isNull);
      expect(repository.lastUpdated?.dailyTargetMinutes, 40);
      expect(repository.lastUpdated?.haidEnabled, isFalse);
      expect(cubit.gender, isNull);
      expect(cubit.dailyTargetMinutes, 40);
    });

    test('saveProfile tetap mengoptimalkan state saat API gagal', () async {
      repository.fail = true;

      final result = await cubit.saveProfile(
        gender: 'male',
        dailyTargetMinutes: 25,
      );

      expect(result.isLeft(), isTrue);
      expect(cubit.gender, 'male');
      expect(cubit.dailyTargetMinutes, 25);
    });
  });
}
