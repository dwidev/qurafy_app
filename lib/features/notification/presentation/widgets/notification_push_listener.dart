import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../bloc/notification_push_bloc.dart';
import '../bloc/notification_push_event.dart';
import '../bloc/notification_push_state.dart';
import 'notification_navigation.dart';

/// Pekerjaan push pemberitahuan sistem: menandai terbaca saat diketuk,
/// membuka tujuan yang ditunjuk, merender pesan yang tiba di depan, dan
/// menjalankan aksi "matikan" pada mutiara ayat.
///
/// Dipasang di halaman dashboard bersama `ReminderPushListener` — layar
/// pertama setelah pengguna masuk — bukan di akar aplikasi: pendaftaran
/// perangkat butuh sesi yang sah. Dashboard tetap hidup selama tab lain
/// dibuka (shell memakai `IndexedStack`), jadi ketukan notifikasi tetap
/// tertangani dari layar mana pun setelah masuk.
///
/// Widget ini tidak menampilkan apa pun — kegagalan pekerjaan latar tidak
/// diberitahukan sebagai layar.
class NotificationPushListener extends StatelessWidget {
  final Widget child;

  const NotificationPushListener({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<NotificationPushBloc>()..add(const NotificationPushStarted()),
      child: BlocListener<NotificationPushBloc, NotificationPushState>(
        listenWhen: (previous, current) =>
            previous.pendingTarget != current.pendingTarget &&
            current.pendingTarget != null,
        listener: (context, state) {
          final target = state.pendingTarget;
          if (target == null) return;

          openNotificationTarget(context, target);

          context.read<NotificationPushBloc>().add(
            const NotificationPushNavigationConsumed(),
          );
        },
        child: child,
      ),
    );
  }
}
