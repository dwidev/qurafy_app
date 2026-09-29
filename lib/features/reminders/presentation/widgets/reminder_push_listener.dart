import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import '../bloc/reminder_push_bloc.dart';
import '../bloc/reminder_push_event.dart';
import '../bloc/reminder_push_state.dart';

/// Pekerjaan push pengingat: mendaftarkan token perangkat, mencatat ketukan,
/// merender notifikasi yang tiba di depan, dan menjalankan aksi "matikan".
///
/// Dipasang di halaman dashboard — layar pertama setelah pengguna masuk —
/// bukan di akar aplikasi: pendaftaran perangkat butuh sesi yang sah, jadi
/// menjalankannya sebelum login hanya menghasilkan penolakan. Dashboard tetap
/// hidup selama tab lain dibuka (shell memakai `IndexedStack`), jadi ketukan
/// notifikasi tetap tertangani dari layar mana pun setelah masuk.
///
/// Widget ini tidak menampilkan apa pun — kegagalan pekerjaan latar tidak
/// diberitahukan sebagai layar, karena pekerjaannya berjalan tanpa diminta
/// pengguna.
class ReminderPushListener extends StatelessWidget {
  final Widget child;

  const ReminderPushListener({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<ReminderPushBloc>()..add(const ReminderPushStarted()),
      child: BlocListener<ReminderPushBloc, ReminderPushState>(
        listenWhen: (previous, current) =>
            previous.shouldOpenToday != current.shouldOpenToday,
        listener: (context, state) {
          if (!state.shouldOpenToday) return;

          // Ketukan notifikasi diarahkan ke jadwal hari ini. Bila pengguna
          // sedang di tab lain, dashboard-nya masih hidup tapi tidak terlihat,
          // jadi perpindahan tab tetap diperlukan — dan tidak dilakukan bila
          // sudah berada di sana, supaya halaman tidak dimuat ulang.
          final currentPath = GoRouterState.of(context).uri.path;
          if (currentPath != AppRouter.dashboardPath) {
            context.go(AppRouter.dashboardPath);
          }

          context.read<ReminderPushBloc>().add(
            const ReminderPushNavigationConsumed(),
          );
        },
        child: child,
      ),
    );
  }
}
