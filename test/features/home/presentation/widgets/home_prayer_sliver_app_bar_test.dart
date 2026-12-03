import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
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
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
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

  /// Sama seperti [buildSubject], tapi temanya bisa diganti saat runtime lewat
  /// controller. Dipakai untuk menguji pergantian tema tanpa menggulir.
  Widget buildThemeSwitchable(
    ValueNotifier<ThemeData> themeController,
    ScrollController? controller,
  ) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<PrayerTimeBloc>.value(value: prayerBloc),
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<NotificationBadgeBloc>.value(value: badgeBloc),
      ],
      child: ValueListenableBuilder<ThemeData>(
        valueListenable: themeController,
        builder: (context, theme, _) {
          return MaterialApp(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: theme,
            home: Scaffold(
              body: CustomScrollView(
                controller: controller,
                slivers: [
                  HomePrayerSliverAppBar(showGreeting: true),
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
          );
        },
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
    'saat loading: hanya area lokasi dan waktu sholat yang memakai skeleton',
    (tester) async {
      when(() => prayerBloc.state).thenReturn(const PrayerTimeInitial());
      await tester.pumpWidget(buildSubject());
      await tester.pump();

      expect(find.byType(DashboardGreeting), findsOneWidget);
      expect(find.text('Ahmad'), findsOneWidget);
      expect(find.byIcon(LucideIcons.bell), findsOneWidget);
      expect(find.byType(QfPrayerTimesStripSkeleton), findsOneWidget);
      expect(find.byType(QfShimmer), findsNWidgets(3));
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

  testWidgets(
    'ganti tema terang→gelap langsung terpakai tanpa perlu menggulir',
    (tester) async {
      final themeController = ValueNotifier<ThemeData>(QurafyTheme.light);

      await tester.pumpWidget(buildThemeSwitchable(themeController, null));
      await tester.pumpAndSettle();

      HomePrayerHeaderDelegate currentDelegate() =>
          tester
                  .widget<SliverPersistentHeader>(
                    find.byType(SliverPersistentHeader),
                  )
                  .delegate
              as HomePrayerHeaderDelegate;

      // Gradient header yang sedang tampil (warna terakhir = endColor).
      Color renderedEndColor() {
        final container = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(HomePrayerSliverAppBar),
                matching: find.byType(Container),
              )
              .first,
        );
        final gradient =
            (container.decoration! as BoxDecoration).gradient!
                as LinearGradient;
        return gradient.colors.last;
      }

      // Header membawa mode gelap/terang ke delegate-nya; tanpa itu regenerasi
      // delegate tidak mendeteksi pergantian dan warna lama bertahan sampai
      // digulir.
      final lightDelegate = currentDelegate();
      expect(lightDelegate.isDarkMode, isFalse);
      expect(renderedEndColor(), const Color(0xFFFAFAFA));

      themeController.value = QurafyTheme.dark;
      await tester.pumpAndSettle();

      final darkDelegate = currentDelegate();

      // Delegate harus diganti, bukan dipertahankan dari tema sebelumnya.
      // Tanpa perbaikan di shouldRebuild, delegate-nya identik dan tetap terang
      // sampai user menggulir.
      expect(darkDelegate.isDarkMode, isTrue);
      expect(identical(lightDelegate, darkDelegate), isFalse);

      // Yang paling penting (regresi "patah"): setelah transisi selesai, gradient
      // harus sudah mendarat di endColor gelap **tanpa digulir**. Dulu header
      // berhenti di warna transisi (pucat) karena layer-nya tak ter-repaint
      // penuh — key sliver yang mengikuti endColor memperbaikinya.
      expect(renderedEndColor().computeLuminance(), lessThan(0.05));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'uji regresi: header tidak memakai token tema yang sedang dianimasikan',
    (tester) async {
      // Meniru perilaku `AnimatedTheme` milik MaterialApp: saat tema berganti,
      // `brightness` berubah SEKETIKA, tetapi warna token (paper, dll.) di-*lerp*
      // selama ~200ms. Bila header mengambil endColor dari token yang ter-lerp,
      // frame-frame awal transisi memberi abu-abu (~#848484) dan header bisa
      // "berhenti" di situ — tampak patahan di batas bawah header, baru benar
      // setelah digulir. Test ini memaksa tema "setengah transisi" itu dan
      // memastikan gradient tetap memakai warna target yang final.
      final theme = ValueNotifier<ThemeData>(QurafyTheme.light);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<PrayerTimeBloc>.value(value: prayerBloc),
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<NotificationBadgeBloc>.value(value: badgeBloc),
          ],
          child: ValueListenableBuilder<ThemeData>(
            valueListenable: theme,
            builder: (context, value, _) => MaterialApp(
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: value,
              home: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    HomePrayerSliverAppBar(showGreeting: true),
                    const SliverToBoxAdapter(child: SizedBox(height: 1200)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tema gelap "setengah jalan": brightness sudah gelap, tapi token warna
      // masih di tengah lerp dari tema terang (paper = abu-abu #848484).
      theme.value = QurafyTheme.dark.copyWith(
        extensions: <ThemeExtension<dynamic>>[
          QurafyColors.dark.copyWith(paper: const Color(0xFF848484)),
          QurafyTypography.standard,
        ],
      );
      await tester.pumpAndSettle();

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(HomePrayerSliverAppBar),
              matching: find.byType(Container),
            )
            .first,
      );
      final gradient =
          (container.decoration! as BoxDecoration).gradient! as LinearGradient;
      final end = gradient.colors.last;

      // EndColor harus warna target gelap (#0A0A0A), bukan abu-abu lerp #848484.
      expect(end, PrayerVisuals.darkPageColor);
      expect(tester.takeException(), isNull);
    },
  );
}
