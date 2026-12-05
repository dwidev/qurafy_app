import 'dart:async';

import 'package:flutter/widgets.dart';

/// Pekerjaan startup yang boleh berjalan setelah frame pertama.
///
/// Semua [tasks] dijalankan tanpa ditunggu supaya UI tidak tertahan. Permintaan
/// izin notifikasi menunggu perkenalan selesai agar dialog sistem tidak muncul
/// di atas layar onboarding.
class DeferredStartup {
  DeferredStartup._();

  static void schedule({
    required bool Function() isOnboardingComplete,
    required Stream<bool> onboardingState,
    required Future<void> Function() requestPermission,
    required List<Future<void> Function()> tasks,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final task in tasks) {
        unawaited(task());
      }

      if (isOnboardingComplete()) {
        unawaited(requestPermission());
        return;
      }

      late final StreamSubscription<bool> subscription;
      subscription = onboardingState.listen((complete) {
        if (!complete) return;
        subscription.cancel();
        // Biarkan navigasi setelah onboarding selesai lebih dulu, supaya
        // dialog izin tidak jatuh di atas halaman perkenalan.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => unawaited(requestPermission()),
        );
        WidgetsBinding.instance.scheduleFrame();
      });
    });
  }
}
