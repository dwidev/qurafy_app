import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/localization/app_language.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_preferences_bloc.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_preferences_event.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_preferences_state.dart';
import 'package:qurafy_app/features/notification/presentation/pages/notification_settings_page.dart';
import 'package:qurafy_app/features/reminders/presentation/bloc/reminder_settings_bloc.dart';
import 'package:qurafy_app/features/reminders/presentation/bloc/reminder_settings_event.dart';
import 'package:qurafy_app/features/reminders/presentation/bloc/reminder_settings_state.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

class _MockReminderSettingsBloc
    extends MockBloc<ReminderSettingsEvent, ReminderSettingsState>
    implements ReminderSettingsBloc {}

class _MockNotificationPreferencesBloc
    extends MockBloc<NotificationPreferencesEvent, NotificationPreferencesState>
    implements NotificationPreferencesBloc {}

class _FakeLocaleCubit extends MockCubit<AppLanguage> implements LocaleCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockReminderSettingsBloc reminderBloc;
  late _MockNotificationPreferencesBloc preferencesBloc;
  late _FakeLocaleCubit localeCubit;

  setUpAll(() {
    registerFallbackValue(const RemindersLoadRequested(language: 'id'));
    registerFallbackValue(const HikmahEnabledToggled(true));
  });

  var permissionStatusIndex = 0;

  setUp(() {
    reminderBloc = _MockReminderSettingsBloc();
    preferencesBloc = _MockNotificationPreferencesBloc();
    localeCubit = _FakeLocaleCubit();

    when(() => localeCubit.state).thenReturn(AppLanguage.id);
    when(() => reminderBloc.state).thenReturn(const ReminderSettingsInitial());
    when(() => preferencesBloc.state)
        .thenReturn(const NotificationPreferencesInitial());
    when(() => reminderBloc.add(any())).thenReturn(null);
    when(() => preferencesBloc.add(any())).thenReturn(null);

    getIt
      ..registerFactory<ReminderSettingsBloc>(() => reminderBloc)
      ..registerFactory<NotificationPreferencesBloc>(() => preferencesBloc);

    // permission_handler: status ditolak, dialog tidak akan dibuka.
    const permissionsChannel = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionsChannel, (call) async {
          if (call.method == 'checkPermissionStatus') {
            return permissionStatusIndex; // 0 denied, 1 granted
          }
          return 0;
        });
  });

  tearDown(() async {
    await getIt.reset();
    const permissionsChannel = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionsChannel, null);
  });

  testWidgets('overlay izin tampil, Nanti menutup tanpa ProviderNotFound', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: BlocProvider<LocaleCubit>.value(
          value: localeCubit,
          child: const NotificationSettingsPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.byKey(const ValueKey('notification_permission_later')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('notification_permission_later')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    verify(() => reminderBloc.add(any(that: isA<RemindersLoadRequested>())))
        .called(greaterThanOrEqualTo(1));
  });

  testWidgets('kembali dari Settings dengan izin aktif menutup overlay', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: BlocProvider<LocaleCubit>.value(
          value: localeCubit,
          child: const NotificationSettingsPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.byKey(const ValueKey('notification_permission_later')),
      findsOneWidget,
    );

    // Simulasi pengguna menyalakan izin di Settings lalu kembali ke app.
    permissionStatusIndex = 1;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.byKey(const ValueKey('notification_permission_later')),
      findsNothing,
    );
    verify(() => reminderBloc.add(any(that: isA<RemindersLoadRequested>())))
        .called(greaterThanOrEqualTo(1));
  });
}
