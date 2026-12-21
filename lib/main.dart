import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_profile_cubit.dart';
import 'package:qurafy_app/features/settings/presentation/cubit/user_profile_cubit.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:overlay_support/overlay_support.dart';

import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qurafy_app/core/constants/app_identity.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/ramadan_ornaments.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';

import 'package:qurafy_app/features/haid/presentation/bloc/haid_cubit.dart';
import 'package:qurafy_app/features/haid/presentation/bloc/haid_state.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_cubit.dart';

import 'package:qurafy_app/core/errors/crashlytics_reporter.dart';
import 'package:qurafy_app/core/localization/app_language.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/localization/localized_copy.dart';
import 'package:qurafy_app/core/network/timezone_interceptor.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/services/audio/audio_service_readiness.dart';
import 'package:qurafy_app/core/services/audio/chapter_audio_handler.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/session/session_expiry_notifier.dart';
import 'package:qurafy_app/core/startup/deferred_startup.dart';
import 'package:qurafy_app/core/services/reminder_notification_presenter.dart';
import 'package:qurafy_app/core/services/reminder_push_notification_service.dart';
import 'package:qurafy_app/core/services/entitlement_background_handler.dart';
import 'package:qurafy_app/core/services/entitlement_notification_presenter.dart';
import 'package:qurafy_app/core/services/system_notification_presenter.dart';
import 'package:qurafy_app/core/services/system_push_notification_service.dart';
import 'package:qurafy_app/core/time/timezone_change_handler.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/focus_lock/presentation/bloc/focus_lock_bloc.dart';
import 'package:qurafy_app/features/focus_lock/presentation/bloc/focus_lock_event.dart';
import 'package:qurafy_app/features/focus_lock/presentation/widgets/focus_lock_failure_listener.dart';
import 'package:qurafy_app/features/focus_lock/presentation/widgets/focus_lock_status_refresh.dart';
import 'package:qurafy_app/features/habit_tracker/domain/repositories/habit_reminder_scheduler.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/get_habits_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/sync_habit_reminders_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/habit_reminder_listener.dart';
import 'package:qurafy_app/features/prayer_time/domain/repositories/prayer_alarm_scheduler.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/adhan_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/adhan_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/entitlement_push_listener.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/entitlement_trophy_listener.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/purchase_reconciler_listener.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Firebase & Crashlytics
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(entitlementBackgroundHandler);
    FlutterError.onError = CrashlyticsReporter.reportFlutterError;
    PlatformDispatcher.instance.onError = (error, stack) {
      CrashlyticsReporter.reportException(error, stack, fatal: true);
      return true;
    };
  } catch (_) {
    // Ignored in dev environments without native google-services configuration
  }

  // 2. Configure Dependencies (GetIt / Injectable)
  await configureDependencies();

  // Sesi yang mati di lapisan jaringan (refresh token ditolak atau gagal)
  // harus mengembalikan pengguna ke layar masuk. Tanpa listener ini, token
  // sudah dihapus tetapi layar tetap menampilkan UI login-palsu.
  final authBloc = getIt<AuthBloc>();
  getIt<SessionExpiryNotifier>().onExpired.listen((_) {
    if (!authBloc.isClosed && authBloc.state is Authenticated) {
      authBloc.add(const AuthLogoutRequested());
    }
  });

  // Zona perangkat bisa berubah saat app di latar belakang (perjalanan /
  // DST); penyelarasan cache `X-Timezone` dan alarm ditangani di `MyApp`.

  // 3. Zona waktu untuk penjadwalan alarm waktu sholat. Plugin notifikasi
  //    memakai `tz.local`, jadi zona perangkat harus dipasang sebelum alarm
  //    pertama dijadwalkan.
  tz_data.initializeTimeZones();
  try {
    final localZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localZone.identifier));
  } catch (_) {
    // Zona bawaan paket sudah cukup bila platform tidak menjawab.
  }

  // 4. Siapkan presenter notifikasi. Kanal Android harus terdaftar sebelum
  //    push pertama tiba, sedangkan plugin `audio_service` dan push FCM boleh
  //    menyusul setelah frame pertama.
  final startupLanguage = getIt<LocaleCubit>().state.code;
  await getIt<ReminderNotificationPresenter>().initialize(
    language: startupLanguage,
  );
  await getIt<SystemNotificationPresenter>().initialize(
    language: startupLanguage,
  );
  await getIt<EntitlementNotificationPresenter>().initialize(
    language: startupLanguage,
  );

  // 5. init locale — data tanggal kedua bahasa, karena bahasa bisa diganti
  //    saat aplikasi berjalan.
  await Future.wait([
    initializeDateFormatting('en_US', null),
    initializeDateFormatting('id_ID', null),
  ]);

  DeferredStartup.schedule(
    tasks: [
      () async {
        final language = getIt<LocaleCubit>().state.code;
        final copy = await localizationsFor(language);
        await AudioServiceReadiness.start(
          () => AudioService.init(
            builder: () => getIt<ChapterAudioHandler>(),
            config: AudioServiceConfig(
              androidNotificationIcon: 'drawable/ic_notification',
              androidNotificationChannelId: AppIdentity.notificationChannelId,
              androidNotificationChannelName: copy.playerChannelName,
              androidNotificationOngoing: true,
              androidStopForegroundOnPause: true,
            ),
          ),
        );
      },
      () => getIt<ReminderPushNotificationService>().initialize(),
      () => getIt<SystemPushNotificationService>().initialize(),
    ],
  );

  runApp(const MyApp());
}

/// Menyesuaikan notifikasi yang sudah terjadwal dengan bahasa baru.
///
/// Hanya dipicu perubahan bahasa, bukan setiap app kembali ke depan. Kegagalan
/// di sini tidak boleh menjatuhkan startup maupun pergantian bahasa.
Future<void> _rescheduleNotificationsForLanguage(String language) async {
  try {
    await getIt<PrayerAlarmScheduler>().refreshChannels(language: language);
  } catch (error) {
    debugPrint('[locale] gagal menyegarkan kanal sholat: $error');
  }

  try {
    await getIt<HabitReminderScheduler>().refreshChannels(language: language);
    await _resyncHabitReminders(language);
  } catch (error) {
    debugPrint('[locale] gagal menjadwalkan ulang pengingat habit: $error');
  }
}

/// Menyusun ulang pengingat habit dengan bahasa dan zona waktu aktif saat ini.
Future<void> _resyncHabitReminders(String language) async {
  final result = await getIt<GetHabitsUseCase>()(const GetHabitsParams());
  final habits = result.fold((_) => null, (day) => day.habits);
  if (habits == null) return;
  await getIt<SyncHabitRemindersUseCase>()(
    SyncHabitRemindersParams(
      habits: habits,
      now: DateTime.now(),
      language: language,
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppLifecycleListener _lifecycleListener;
  late final TimezoneChangeHandler _timezoneChangeHandler;
  String? _lastSettingsGender;

  @override
  void initState() {
    super.initState();
    _timezoneChangeHandler = TimezoneChangeHandler(
      readPlatformZone: () async =>
          (await FlutterTimezone.getLocalTimezone()).identifier,
      installedZone: () => tz.local.name,
      onZoneChanged: _onTimezoneChanged,
    );
    _lifecycleListener = AppLifecycleListener(onResume: _onResume);
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  /// Saat status haid berubah, alarm salat dan pengingat habit disusun ulang:
  /// salat dan habit puasa dilewati selama haid aktif.
  Future<void> _onHaidChanged() async {
    final language = getIt<LocaleCubit>().state.code;
    try {
      getIt<AdhanBloc>().add(AdhanLoadRequested(language: language));
    } catch (error) {
      debugPrint('[haid] gagal menjadwalkan ulang alarm sholat: $error');
    }
    await _resyncHabitReminders(language);
  }

  void _onResume() {
    TimezoneInterceptor.invalidate();
    _timezoneChangeHandler.syncOnResume();
  }

  /// Dipanggil hanya saat zona perangkat berubah: pasang zona baru sebagai
  /// `tz.local`, lalu jadwalkan ulang alarm sholat dan pengingat habit.
  Future<void> _onTimezoneChanged(String zone) async {
    tz.setLocalLocation(tz.getLocation(zone));
    if (!mounted) return;

    final language = getIt<LocaleCubit>().state.code;
    try {
      // AdhanBloc disediakan di bawah State ini, jadi ambil dari GetIt seperti
      // jalur habit; context State tidak bisa menemukan provider-nya.
      getIt<AdhanBloc>().add(AdhanLoadRequested(language: language));
    } catch (error) {
      debugPrint('[timezone] gagal menjadwalkan ulang alarm sholat: $error');
    }
    await _resyncHabitReminders(language);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => getIt<AuthBloc>()..add(const AuthCheckRequested()),
        ),
        // Preferensi dibaca setelah pengguna masuk (lihat HomePage), bukan
        // saat aplikasi dibuka: sebelum login permintaannya pasti ditolak, dan
        // tema akan menyusul begitu dashboard tampil.
        BlocProvider(create: (_) => getIt<SettingsBloc>()),
        BlocProvider(create: (_) => getIt<PrayerTimeBloc>()),
        // `lazy: false`: jadwal waktu sholat harus dipasang sejak aplikasi
        // hidup, bukan menunggu layar yang pertama membacanya (kalau tidak,
        // membuka app lalu menutupnya di layar login berarti tanpa alarm).
        BlocProvider(
          lazy: false,
          create: (_) => getIt<AdhanBloc>()
            ..add(
              AdhanLoadRequested(language: getIt<LocaleCubit>().state.code),
            ),
        ),
        // Shield hidup di level OS dan dipakai beberapa layar sekaligus
        // (sheet fokus, sesi fisik, sesi digital, splash), jadi state-nya
        // dipegang satu instance di akar aplikasi.
        BlocProvider(
          create: (_) =>
              getIt<FocusLockBloc>()..add(const FocusLockLoadRequested()),
        ),
        BlocProvider(create: (_) => getIt<EntitlementCubit>()),
        BlocProvider.value(value: getIt<LocaleCubit>()),
        BlocProvider(create: (_) => getIt<UserProfileCubit>()),
        BlocProvider(create: (_) => getIt<OnboardingProfileCubit>()),
        BlocProvider.value(value: getIt<HaidCubit>()),
        BlocProvider(create: (_) => getIt<MilestoneCubit>()),
      ],
      child: BlocListener<HaidCubit, HaidState>(
        listenWhen: (previous, current) =>
            previous.isActive != current.isActive,
        listener: (context, _) => unawaited(_onHaidChanged()),
        child: BlocListener<AuthBloc, AuthState>(
          // Saat keluar dari akun, kembalikan preferensi tamu — jangan biarkan
          // preferensi user login terbawa ke sesi tanpa login.
          // AuthBloc selalu melewati AuthLoading sebelum Authenticated/
          // Unauthenticated, jadi jangan syaratkan state sebelumnya.
          listenWhen: (previous, current) =>
              (current is Unauthenticated && previous is! Unauthenticated) ||
              (current is Authenticated &&
                  (previous is! Authenticated ||
                      previous.user.id != current.user.id)),
          listener: (context, state) {
            if (state is Unauthenticated) {
              context.read<HaidCubit>().reset();
              context.read<UserProfileCubit>().reset();
              context.read<MilestoneCubit>().reset();
              context.read<SettingsBloc>().add(const UseGuestSettingsEvent());
              getIt<HabitReminderScheduler>().cancelAll();
            } else if (state is Authenticated) {
              // Akun bisa berganti tanpa melewati Unauthenticated; semua state
              // haid/profil lama dibuang sebelum settings akun baru dimuat.
              context.read<HaidCubit>().reset();
              context.read<UserProfileCubit>().reset();
              context.read<MilestoneCubit>().reset();
              context.read<SettingsBloc>().add(const LoadSettingsEvent());
            }
          },
          child: BlocListener<SettingsBloc, SettingsState>(
            // Bahasa server hanya dipakai sebagai nilai awal saat perangkat
            // belum punya pilihan sendiri (lihat LocaleCubit). Perubahan gender
            // menyegarkan label Jumat dan alarm salat.
            listenWhen: (previous, current) =>
                current is SettingsLoaded &&
                (previous is! SettingsLoaded ||
                    previous.settings.language != current.settings.language ||
                    previous.settings.gender != current.settings.gender ||
                    previous.settings.haidEnabled !=
                        current.settings.haidEnabled ||
                    previous.settings.haidQuranNotice !=
                        current.settings.haidQuranNotice ||
                    previous.settings.periodLengthDays !=
                        current.settings.periodLengthDays),
            listener: (context, state) {
              if (state is! SettingsLoaded) return;
              final settings = state.settings;
              getIt<LocaleCubit>().adoptServerLanguage(settings.language);
              final haidEnabled =
                  settings.gender == 'female' && settings.haidEnabled;
              final haidCubit = context.read<HaidCubit>();
              haidCubit.applySettings(
                enabled: haidEnabled,
                quranNoticeEnabled: settings.haidQuranNotice,
                periodLengthDays: settings.periodLengthDays,
              );
              if (haidEnabled) {
                unawaited(haidCubit.load());
              }
              if (_lastSettingsGender == settings.gender) return;
              _lastSettingsGender = state.settings.gender;
              final language = getIt<LocaleCubit>().state.code;
              context.read<AdhanBloc>().add(
                AdhanLoadRequested(language: language),
              );
              context.read<PrayerTimeBloc>().add(
                const LoadPrayerTimeEvent(forceRefresh: true),
              );
            },
            child: BlocBuilder<SettingsBloc, SettingsState>(
              buildWhen: (prev, curr) =>
                  curr is SettingsLoaded &&
                  (prev is! SettingsLoaded ||
                      prev.settings.theme != curr.settings.theme),
              builder: (context, settingsState) {
                final themeStr = settingsState is SettingsLoaded
                    ? settingsState.settings.theme
                    : 'light';

                final ThemeMode themeMode;
                if (themeStr == 'light') {
                  themeMode = ThemeMode.light;
                } else if (themeStr == 'dark') {
                  themeMode = ThemeMode.dark;
                } else {
                  themeMode = ThemeMode.system;
                }

                return BlocListener<LocaleCubit, AppLanguage>(
                  listenWhen: (previous, current) => previous != current,
                  listener: (context, language) {
                    getIt<ReminderNotificationPresenter>().initialize(
                      language: language.code,
                    );
                    getIt<SystemNotificationPresenter>().initialize(
                      language: language.code,
                    );
                    getIt<EntitlementNotificationPresenter>().initialize(
                      language: language.code,
                    );
                    context.read<AdhanBloc>().add(
                      AdhanLoadRequested(language: language.code),
                    );
                    _rescheduleNotificationsForLanguage(language.code);
                  },
                  child: OverlaySupport.global(
                    child: BlocBuilder<LocaleCubit, AppLanguage>(
                      builder: (context, language) => MaterialApp.router(
                        debugShowCheckedModeBanner: false,
                        title: 'Qurafy',
                        theme: QurafyTheme.light,
                        darkTheme: QurafyTheme.dark,
                        themeMode: themeMode,
                        routerConfig: AppRouter.router,
                        locale: Locale(language.code),
                        supportedLocales: AppLocalizations.supportedLocales,
                        localizationsDelegates:
                            AppLocalizations.localizationsDelegates,
                        // Kegagalan kunci aplikasi dipasang/dilepas di luar layar yang
                        // memicunya, jadi pesannya ditampilkan di akar aplikasi supaya
                        // tidak ada lagi penolakan native yang lewat tanpa jejak.
                        // Penyegaran status juga di sini: izin Android hanya berubah di
                        // Pengaturan sistem, jadi statusnya dibaca ulang tiap aplikasi
                        // kembali ke depan.
                        // Listener di akar aplikasi juga menangani penutupan keyboard
                        // otomatis saat pengguna mengetuk di luar bidang input.
                        builder: (context, child) {
                          final appShell = Listener(
                            onPointerDown: (_) {
                              final currentFocus =
                                  FocusManager.instance.primaryFocus;
                              if (currentFocus != null &&
                                  currentFocus.hasFocus) {
                                currentFocus.unfocus();
                              }
                            },
                            behavior: HitTestBehavior.translucent,
                            child: EntitlementTrophyListener(
                              child: PurchaseReconcilerListener(
                                child: EntitlementPushListener(
                                  child: HabitReminderListener(
                                    child: FocusLockStatusRefresh(
                                      child: FocusLockFailureListener(
                                        child: child ?? const SizedBox.shrink(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                          return ValueListenableBuilder<bool>(
                            valueListenable: RamadanPreviewMode.instance,
                            builder: (context, isRamadanPreview, _) {
                              final baseTheme = Theme.of(context);
                              final baseColor =
                                  baseTheme.brightness == Brightness.dark
                                  ? QurafyColors.dark.paper
                                  : QurafyColors.light.paper;
                              if (!isRamadanPreview) {
                                return ColoredBox(
                                  color: baseColor,
                                  child: appShell,
                                );
                              }
                              return Theme(
                                data: RamadanTheme.themeFor(baseTheme),
                                child: RamadanAppBackground(
                                  baseColor: baseColor,
                                  child: appShell,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
