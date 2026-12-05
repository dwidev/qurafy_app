import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_preferences.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_preferences_bloc.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_preferences_state.dart';
import 'package:qurafy_app/features/notification/presentation/pages/notification_info_page.dart';
import 'package:qurafy_app/features/notification/presentation/pages/notification_settings_page.dart';
import 'package:qurafy_app/features/reminders/domain/entities/reminder_kind.dart';
import 'package:qurafy_app/features/reminders/domain/entities/reminder_kind_state.dart';
import 'package:qurafy_app/features/reminders/domain/entities/reminder_settings.dart';
import 'package:qurafy_app/features/reminders/presentation/bloc/reminder_settings_bloc.dart';
import 'package:qurafy_app/features/reminders/presentation/bloc/reminder_settings_state.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../../helpers/test_locale_cubit.dart';

class MockReminderBloc extends Mock implements ReminderSettingsBloc {}

class MockNotifBloc extends Mock implements NotificationPreferencesBloc {}

void main() {
  tearDown(getIt.reset);

  testWidgets('ikon info membuka halaman penjelasan, lalu kembali', (
    tester,
  ) async {
    final reminderBloc = MockReminderBloc();
    when(() => reminderBloc.state).thenReturn(
      const ReminderSettingsLoaded(
        settings: ReminderSettings(
          offerAvailable: true,
          tier: ReminderTier.pro,
          kinds: [ReminderKindState(kind: ReminderKind.daily, isActive: true)],
        ),
      ),
    );
    when(() => reminderBloc.stream).thenAnswer((_) => const Stream.empty());
    when(reminderBloc.close).thenAnswer((_) async {});

    final notifBloc = MockNotifBloc();
    when(() => notifBloc.state).thenReturn(
      const NotificationPreferencesLoaded(
        preferences: NotificationPreferences(),
      ),
    );
    when(() => notifBloc.stream).thenAnswer((_) => const Stream.empty());
    when(notifBloc.close).thenAnswer((_) async {});

    getIt.registerSingleton<ReminderSettingsBloc>(reminderBloc);
    getIt.registerSingleton<NotificationPreferencesBloc>(notifBloc);

    final router = GoRouter(
      initialLocation: '/settings/notifications',
      routes: [
        GoRoute(
          path: '/settings/notifications',
          builder: (context, state) => const NotificationSettingsPage(),
        ),
        GoRoute(
          path: NotificationInfoPage.path,
          builder: (context, state) => const NotificationInfoPage(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      BlocProvider<LocaleCubit>.value(
        value: buildTestLocaleCubit(),
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: QurafyTheme.light,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Pemberitahuan'), findsOneWidget);
    expect(find.text('Tentang pengaturan notifikasi'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(LucideIcons.info),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentang pengaturan notifikasi'), findsOneWidget);
    expect(find.text('Mutiara ayat harian'), findsOneWidget);

    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await tester.pumpAndSettle();

    expect(find.text('Pemberitahuan'), findsOneWidget);
    expect(find.text('Tentang pengaturan notifikasi'), findsNothing);
  });
}
