import 'dart:async';

import 'package:flutter/widgets.dart';

/// Pekerjaan startup yang boleh berjalan setelah frame pertama.
///
/// Semua [tasks] dijalankan tanpa ditunggu supaya UI tidak tertahan. Permintaan
/// izin notifikasi tidak lagi dijadwalkan di sini agar hanya tampil di halaman
/// izin onboarding.
class DeferredStartup {
  DeferredStartup._();

  static void schedule({required List<Future<void> Function()> tasks}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final task in tasks) {
        unawaited(task());
      }
    });
  }
}
