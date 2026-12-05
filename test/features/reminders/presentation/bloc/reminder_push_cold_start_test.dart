import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/services/reminder_notification_presenter.dart';
import 'package:qurafy_app/core/services/reminder_push_notification_service.dart';
import 'package:qurafy_app/features/reminders/domain/entities/reminder_kind.dart';
import 'package:qurafy_app/features/reminders/domain/entities/reminder_push_payload.dart';
import 'package:qurafy_app/features/reminders/domain/usecases/disable_reminders_use_case.dart';
import 'package:qurafy_app/features/reminders/domain/usecases/record_reminder_opened_use_case.dart';
import 'package:qurafy_app/features/reminders/domain/usecases/register_device_use_case.dart';
import 'package:qurafy_app/features/reminders/presentation/bloc/reminder_push_bloc.dart';
import 'package:qurafy_app/features/reminders/presentation/bloc/reminder_push_event.dart';
import 'package:qurafy_app/features/reminders/presentation/bloc/reminder_push_state.dart';

class _MockRegisterDevice extends Mock implements RegisterDeviceUseCase {}

class _MockRecordOpened extends Mock implements RecordReminderOpenedUseCase {}

class _MockDisableReminders extends Mock implements DisableRemindersUseCase {}

class _MockPushService extends Mock
    implements ReminderPushNotificationService {}

class _MockPresenter extends Mock implements ReminderNotificationPresenter {}

void main() {
  setUpAll(() {
    registerFallbackValue(const ReminderDeviceParams(token: '', platform: ''));
  });

  group('cold start from a reminder notification', () {
    late _MockRegisterDevice registerDevice;
    late _MockRecordOpened recordOpened;
    late _MockDisableReminders disableReminders;
    late _MockPushService pushService;
    late _MockPresenter presenter;

    setUp(() {
      registerDevice = _MockRegisterDevice();
      recordOpened = _MockRecordOpened();
      disableReminders = _MockDisableReminders();
      pushService = _MockPushService();
      presenter = _MockPresenter();

      when(() => pushService.getToken()).thenAnswer((_) async => null);
      when(() => pushService.onTokenRefresh)
          .thenAnswer((_) => const Stream.empty());
      when(() => pushService.onReminderOpened)
          .thenAnswer((_) => const Stream.empty());
      when(() => pushService.onForegroundMessage)
          .thenAnswer((_) => const Stream.empty());
      when(() => pushService.isAppInForeground).thenReturn(true);
      when(() => pushService.getInitialReminderMessage()).thenAnswer(
        (_) async => const ReminderPushPayload(
          kind: ReminderKind.daily,
          reminderLogId: 'log-1',
        ),
      );

      when(() => presenter.onAction).thenAnswer((_) => const Stream.empty());
      when(
        () => presenter.dismiss(
          kind: any(named: 'kind'),
          reminderLogId: any(named: 'reminderLogId'),
        ),
      ).thenAnswer((_) async {});

      when(() => registerDevice(any()))
          .thenAnswer((_) async => const Right(null));
      when(() => recordOpened('log-1'))
          .thenAnswer((_) async => const Right(null));
    });

    blocTest<ReminderPushBloc, ReminderPushState>(
      'reads the launch payload and asks the UI to open today',
      build: () => ReminderPushBloc(
        registerDevice,
        recordOpened,
        disableReminders,
        pushService,
        presenter,
      ),
      act: (bloc) => bloc.add(const ReminderPushStarted()),
      expect: () => [
        isA<ReminderPushState>().having(
          (state) => state.shouldOpenToday,
          'shouldOpenToday',
          isFalse,
        ),
        isA<ReminderPushState>().having(
          (state) => state.shouldOpenToday,
          'shouldOpenToday',
          isTrue,
        ),
      ],
      verify: (_) {
        verify(() => recordOpened('log-1')).called(1);
      },
    );

    test('initial message is fetched only from the started event', () async {
      final bloc = ReminderPushBloc(
        registerDevice,
        recordOpened,
        disableReminders,
        pushService,
        presenter,
      );
      addTearDown(bloc.close);

      verifyNever(pushService.getInitialReminderMessage);

      bloc.add(const ReminderPushStarted());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      verify(pushService.getInitialReminderMessage).called(1);
    });
  });
}
