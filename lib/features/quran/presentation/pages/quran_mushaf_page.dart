import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/reader/qf_mushaf_shell.dart';
import '../../../../core/widgets/reader/mushaf/qf_mushaf_header.dart';

/// Reader mushaf 15 baris per halaman standar Madinah (Naskh) — mode global.
///
/// Halaman ini hanya menyuplai konfigurasi mode baca bebas (tanpa timer, tanpa
/// batas target) ke [QfMushafShell]. Untuk mode sesi plan khatam lihat
/// `KhatamMushafPage`.
class QuranMushafPage extends StatelessWidget {
  final int initialPage;

  const QuranMushafPage({super.key, this.initialPage = 1});

  @override
  Widget build(BuildContext context) {
    return QfMushafShell(
      initialPage: initialPage,
      headerBuilder: (context, info) {
        final surah = info.page?.surahsOnPage.firstOrNull;
        return QfMushafHeader(
          surahName: surah?.nameSimple ?? '',
          surahNameArabic: surah?.nameArabic ?? '',
          pageNumber: info.page?.pageNumber ?? info.activePage,
          juzNumber: info.page?.juzNumber ?? 1,
          onBackPressed: () => context.pop(),
        );
      },
    );
  }
}
