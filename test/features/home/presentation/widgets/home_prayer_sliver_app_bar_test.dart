import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/home/presentation/widgets/dashboard_greeting.dart';
import 'package:qurafy_app/features/home/presentation/widgets/dashboard_header.dart';
import 'package:qurafy_app/features/home/presentation/widgets/prayer_times_strip.dart';
import 'package:qurafy_app/features/home/presentation/widgets/prayer_widget.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_unread_count.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_badge_bloc.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_badge_event.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_badge_state.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_state.dart';

class MockPrayerTimeBloc extends MockBloc<PrayerTimeEvent, PrayerTimeState>
    implements PrayerTimeBloc {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockNotificationBadgeBloc
    extends MockBloc<NotificationBadgeEvent, NotificationBadgeState>
    implements NotificationBadgeBloc {}

void main() {
  late MockPrayerTimeBloc prayerBloc;
  late MockAuthBloc authBloc;
  late MockNotificationBadgeBloc badgeBloc;

  final now = DateTime(2025, 1, 1, 12, 0);
  final schedule = PrayerSchedule(
    locationName: 'Jakarta, ID',
    subuh: DateTime(2025, 1, 1, 4, 30),
    terbit: DateTime(2025, 1, 1, 5, 50),
    dzuhur: DateTime(2025, 1, 1, 12, 0),
    ashar: DateTime(2025, 1, 1, 15, 15),
    maghrib: DateTime(2025, 1, 1, 18, 10),
    isya: DateTime(2025, 1, 1, 19, 25),
    nextPrayer: PrayerType.ashar,
    nextPrayerName: 'Ashar',
    nextPrayerTime: DateTime(2025, 1, 1, 15, 15),
    timeRemainingToNext: const Duration(hours: 3, minutes: 15),
  );

  setUp(() {
    prayerBloc = MockPrayerTimeBloc();
    authBloc = MockAuthBloc();
    badgeBloc = MockNotificationBadgeBloc();

    when(() => prayerBloc.state)
        .thenReturn(PrayerTimeLoaded(schedule: schedule, lastUpdated: now));

    when(() => authBloc.state).thenReturn(
      const Authenticated(
        user: User(
          id: 'user-1',
          firebaseUid: 'firebase-1',
          name: 'Ahmad',
          email: 'test@qurafy.com',
        ),
      ),
    );

    when(() => badgeBloc.state).thenReturn(
      const NotificationBadgeState(
        unreadCount: NotificationUnreadCount(total: 3),
      ),
    );
  });

  Widget buildSubject({
    bool showGreeting = true,
    int? unreadCount,
    ScrollController? controller,
  }) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<PrayerTimeBloc>.value(value: prayerBloc),
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<NotificationBadgeBloc>.value(value: badgeBloc),
      ],
      child: MaterialApp(
        theme: QurafyTheme.light,
        home: Scaffold(
          body: CustomScrollView(
            controller: controller,
            slivers: [
              HomePrayerSliverAppBar(
                showGreeting: showGreeting,
                unreadCount: unreadCount,
              ),
              SliverToBoxAdapter(
                child: Container(
                  height: 1200,
                  color: Colors.white,
                  child: const Text('Isi Halaman'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets(
    'saat state PrayerTimeInitial (belum loaded): tidak melempar layoutExtent exceeds paintExtent',
    (tester) async {
      when(() => prayerBloc.state).thenReturn(const PrayerTimeInitial());
      await tester.pumpWidget(buildSubject());
      await tester.pump();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'saat expanded: menampilkan header lokasi, strip sholat, dan greeting',
    (tester) async {
      await tester.pumpWidget(buildSubject(showGreeting: true));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardHeader), findsOneWidget);
      expect(find.byType(PrayerTimesStrip), findsOneWidget);
      expect(find.byType(DashboardGreeting), findsOneWidget);
      expect(find.text('Jakarta, ID'), findsOneWidget);
      expect(find.text('Ahmad'), findsOneWidget);
      expect(find.byIcon(LucideIcons.bell), findsOneWidget);
    },
  );

  testWidgets(
    'saat scroll ke bawah: sliver menyusut tanpa render overflow dan sapaan pindah ke bawah lokasi',
    (tester) async {
      final controller = ScrollController();
      await tester.pumpWidget(buildSubject(controller: controller));
      await tester.pumpAndSettle();

      // Di awal (expanded), sapaan mini satu baris belum muncul
      expect(find.text('Assalamu\'alaikum, Ahmad'), findsNothing);

      // Scroll ke bawah 300px (header menciut ke minExtent)
      controller.jumpTo(300.0);
      await tester.pumpAndSettle();

      // Tidak ada error overflow
      expect(tester.takeException(), isNull);

      // Header terpin tetap ada di layar
      expect(find.byType(DashboardHeader), findsOneWidget);
      expect(find.byIcon(LucideIcons.bell), findsOneWidget);
      expect(find.text('Jakarta, ID'), findsOneWidget);

      // Sapaan nama kini berpindah ke bawah lokasi di app bar
      expect(find.text('Assalamu\'alaikum, Ahmad'), findsOneWidget);
    },
  );

  testWidgets('saat showGreeting false: tidak menampilkan DashboardGreeting', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(showGreeting: false));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardGreeting), findsNothing);
    expect(find.byType(DashboardHeader), findsOneWidget);
    expect(find.byType(PrayerTimesStrip), findsOneWidget);
  });

  testWidgets('unreadCount dari parameter menimpa nilai dari badge bloc', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(unreadCount: 7));
    await tester.pumpAndSettle();

    expect(find.text('7'), findsOneWidget);
  });
}
