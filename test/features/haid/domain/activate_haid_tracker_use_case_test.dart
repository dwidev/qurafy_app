import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/haid/domain/usecases/activate_haid_tracker_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/create_haid_period_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/get_settings_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/update_settings_use_case.dart';

import '../fake_haid_repository.dart';

void main() {
  test('aktivasi tracker menyimpan periodLengthDays dan haidEnabled', () async {
    final haidRepository = FakeHaidRepository();
    final settingsRepository = FakeHaidSettingsRepository();
    final useCase = ActivateHaidTrackerUseCase(
      GetSettingsUseCase(settingsRepository),
      UpdateSettingsUseCase(settingsRepository),
      CreateHaidPeriodUseCase(haidRepository),
    );

    final result = await useCase(
      ActivateHaidTrackerParams(
        periodDays: 9,
        cycleDays: 28,
        lastStart: DateTime.now().subtract(const Duration(days: 10)),
      ),
    );

    expect(result.isRight(), isTrue);
    expect(settingsRepository.current.haidEnabled, isTrue);
    expect(settingsRepository.current.periodLengthDays, 9);
    expect(haidRepository.periods.single.endedOn, isNotNull);
  });
}
