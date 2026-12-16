import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/data/quran_data.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import '../../domain/entities/notification_target.dart';

/// Membuka tujuan sebuah pemberitahuan.
///
/// Daftar dan ketukan notifikasi memakai fungsi ini, sehingga tautan dalam
/// aplikasi untuk keduanya adalah kode yang sama dan tidak dapat menyimpang
/// (`docs/notifications.md` §4.3).
void openNotificationTarget(BuildContext context, NotificationTarget target) {
  switch (target) {
    case HaidPauseTarget():
      context.push(AppRouter.haidPausePath);
    case KhatamPlanTarget():
      // Rencana adalah salah satu tab shell, jadi perpindahan tab `go` yang
      // benar — `push` akan menumpuk layar di atas tab yang sedang terbuka.
      context.go(AppRouter.planPath);
    case QuranVerseTarget(:final chapter, :final verse):
      context.push(
        '${AppRouter.quranReaderPath}?${readerQuery(chapter, verse)}',
      );
    case WeeklyRecapTarget(:final weekStart):
      // `push`, bukan `go`: halaman rekap berdiri di atas tab yang sedang
      // terbuka dan punya tombol kembali sendiri. Nilainya diteruskan apa
      // adanya — `weekStart` dari payload sudah dalam bentuk yang sama dengan
      // yang dibaca rute.
      context.push(
        '${AppRouter.weeklyRecapPath}'
        '?weekStart=${Uri.encodeQueryComponent(weekStart)}',
      );
  }
}

/// Query pembaca untuk satu ayat, dipakai juga oleh pengujian dan oleh rute
/// yang dibuka dari luar layar ini.
String readerQuery(int chapter, int verse) {
  final surahName = _surahName(chapter);
  return 'chapter=$chapter'
      '&surahName=${Uri.encodeComponent(surahName)}'
      '&initialVerse=$verse';
}

/// Nama surah dari data lokal. Nomor di luar rentang berarti data server dan
/// data aplikasi tidak sinkron; judul kosong lebih baik daripada melempar.
String _surahName(int chapter) {
  if (chapter < 1 || chapter > quranSurahs.length) return '';
  return quranSurahs[chapter - 1].name;
}
