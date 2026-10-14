import 'package:intl/date_symbol_data_local.dart';
import 'package:overlay_support/overlay_support.dart';

import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/services/notification_permission_service.dart';
import 'package:qurafy_app/core/services/reminder_notification_presenter.dart';
import 'package:qurafy_app/core/services/reminder_push_notification_service.dart';
import 'package:qurafy_app/core/services/system_notification_presenter.dart';
import 'package:qurafy_app/core/services/system_push_notification_service.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/focus_lock/presentation/bloc/focus_lock_bloc.dart';
import 'package:qurafy_app/features/focus_lock/presentation/bloc/focus_lock_event.dart';
import 'package:qurafy_app/features/focus_lock/presentation/widgets/focus_lock_failure_listener.dart';
import 'package:qurafy_app/features/focus_lock/presentation/widgets/focus_lock_status_refresh.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';

/// Diagnostik sementara untuk jalur pesan latar.
///
/// Hanya mencatat — tidak menampilkan apa pun — supaya bisa dipastikan apakah
/// pesan yang tiba saat aplikasi tidak di depan benar-benar sampai ke
/// aplikasi, dan dalam bentuk apa. Hapus setelah masalahnya jelas.
@pragma('vm:entry-point')
Future<void> diagnoseBackgroundMessage(RemoteMessage message) async {
  debugPrint(
    '[push/bg] id=${message.messageId} sent=${message.sentTime} '
    'data=${message.data} title=${message.notification?.title}',
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Request runtime notification permission (Android 13+ & iOS) agar notifikasi Alice diizinkan OS
  await NotificationPermissionService.requestNotificationPermission();

  // 2. Initialize Firebase & Crashlytics
  try {
    await Firebase.initializeApp();
    // Diagnostik sementara: memastikan pesan yang tiba saat aplikasi tidak di
    // depan benar-benar sampai. Handler ini tidak menampilkan apa pun — hanya
    // mencatat — supaya perilaku tampilan tidak ikut berubah.
    FirebaseMessaging.onBackgroundMessage(diagnoseBackgroundMessage);
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (_) {
    // Ignored in dev environments without native google-services configuration
  }

  // 3. Configure Dependencies (GetIt / Injectable)
  await configureDependencies();

  // 4. Siapkan push & presenter notifikasi.
  await getIt<ReminderPushNotificationService>().initialize();
  await getIt<SystemPushNotificationService>().initialize();
  await getIt<ReminderNotificationPresenter>().initialize();
  await getIt<SystemNotificationPresenter>().initialize();

  // 5. init locale
  await initializeDateFormatting('id_ID', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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
        // Shield hidup di level OS dan dipakai beberapa layar sekaligus
        // (sheet fokus, sesi fisik, sesi digital, splash), jadi state-nya
        // dipegang satu instance di akar aplikasi.
        BlocProvider(
          create: (_) =>
              getIt<FocusLockBloc>()..add(const FocusLockLoadRequested()),
        ),
        BlocProvider(create: (_) => getIt<EntitlementCubit>()),
      ],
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

          return OverlaySupport.global(
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              title: 'Qurafy',
              theme: QurafyTheme.light,
              darkTheme: QurafyTheme.dark,
              themeMode: themeMode,
              routerConfig: AppRouter.router,
              // Kegagalan kunci aplikasi dipasang/dilepas di luar layar yang
              // memicunya, jadi pesannya ditampilkan di akar aplikasi supaya
              // tidak ada lagi penolakan native yang lewat tanpa jejak.
              // Penyegaran status juga di sini: izin Android hanya berubah di
              // Pengaturan sistem, jadi statusnya dibaca ulang tiap aplikasi
              // kembali ke depan.
              builder: (context, child) => FocusLockStatusRefresh(
                child: FocusLockFailureListener(
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
