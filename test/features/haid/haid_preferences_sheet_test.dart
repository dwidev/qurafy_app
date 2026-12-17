import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_summary.dart';
import 'package:qurafy_app/features/haid/domain/usecases/activate_haid_tracker_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/create_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/delete_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/end_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/get_haid_periods_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/get_haid_summary_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/update_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/presentation/bloc/haid_cubit.dart';
import 'package:qurafy_app/features/haid/presentation/services/haid_notification_center.dart';
import 'package:qurafy_app/features/haid/presentation/widgets/haid_preferences_sheet.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/domain/repositories/settings_repository.dart';
import 'package:qurafy_app/features/settings/domain/usecases/get_settings_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/update_settings_use_case.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import 'fake_haid_repository.dart';

class _MockNotificationCenter extends Mock
    implements HaidNotificationCenter {}

class _SettingsRepo implements SettingsRepository {
  _SettingsRepo(this.current);

  UserSettings current;

  @override
  Future<UserSettings> getSettings() async => current;

  @override
  Future<void> updateSettings(UserSettings settings) async {
    current = settings;
  }
}

void main() {
  late FakeHaidRepository haidRepo;
  late _SettingsRepo settingsRepo;
  late HaidCubit cubit;
  late SettingsBloc settingsBloc;
  late DateTime today;

  setUp(() async {
    today = DateTime.now();
    haidRepo = FakeHaidRepository();
    haidRepo.seedActive(today.subtract(const Duration(days: 2)));
    haidRepo.summary = const HaidSummary(
      completedPeriods: 2,
      averageCycleDays: 28,
      averagePeriodDays: 6,
      periodLengthDays: 7,
    );
    settingsRepo = _SettingsRepo(
      const UserSettings(
        theme: 'light',
        language: 'id',
        gender: 'female',
        haidEnabled: true,
      ),
    );
    settingsBloc = SettingsBloc(
      GetSettingsUseCase(settingsRepo),
      UpdateSettingsUseCase(settingsRepo),
    )..add(const LoadSettingsEvent());
    await Future<void>.delayed(Duration.zero);
    final notificationCenter = _MockNotificationCenter();
    when(() => notificationCenter.endedEarly(language: any(named: 'language')))
        .thenAnswer((_) async {});
    cubit = HaidCubit(
      GetHaidPeriodsUseCase(haidRepo),
      GetHaidSummaryUseCase(haidRepo),
      CreateHaidPeriodUseCase(haidRepo),
      UpdateHaidPeriodUseCase(haidRepo),
      DeleteHaidPeriodUseCase(haidRepo),
      ActivateHaidTrackerUseCase(
        GetSettingsUseCase(settingsRepo),
        UpdateSettingsUseCase(settingsRepo),
        CreateHaidPeriodUseCase(haidRepo),
      ),
      EndHaidPeriodUseCase(haidRepo),
      notificationCenter,
    );
    cubit.applySettings(
      enabled: true,
      quranNoticeEnabled: true,
      periodLengthDays: 7,
    );
    await cubit.load();
  });

  tearDown(() async {
    await cubit.close();
    await settingsBloc.close();
  });

  Widget wrap(Widget child) => MultiBlocProvider(
    providers: [BlocProvider<SettingsBloc>.value(value: settingsBloc)],
    child: MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: QurafyTheme.light,
      home: Scaffold(body: child),
    ),
  );

  testWidgets('sakelar tracker disabled saat haid aktif; tap tidak mengakhiri haid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(HaidPreferencesSheet(cubit: cubit)));
    await tester.pumpAndSettle();

    final switchWidget = tester.widget<Switch>(
      find.byKey(const ValueKey('haid_pref_enabled_switch')),
    );
    expect(switchWidget.onChanged, isNull);
    expect(cubit.state.isActive, isTrue);

    await tester.tap(
      find.byKey(const ValueKey('haid_pref_enabled_switch')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(find.text('Atur target khatam'), findsNothing);
    expect(haidRepo.events, isNot(contains('end')));
    expect(settingsRepo.current.haidEnabled, isTrue);
    expect(cubit.state.isActive, isTrue);
  });

  testWidgets('sakelar quran notice tetap aktif saat haid berlangsung', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(HaidPreferencesSheet(cubit: cubit)));
    await tester.pumpAndSettle();

    final quranSwitch = tester.widget<Switch>(
      find.byKey(const ValueKey('haid_pref_quran_switch')),
    );
    expect(quranSwitch.onChanged, isNotNull);
  });
}
