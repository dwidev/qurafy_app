import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../widgets/hifz_murajaah_view.dart';

/// Layar muraja'ah bebas: satu halaman mushaf dengan teks tersembunyi untuk
/// diuji dari hafalan.
///
/// Tidak punya rencana dan tidak berlanjut ke hafalan baru — beda dengan
/// langkah muraja'ah di sesi hafalan, keduanya memakai [HifzMurajaahView] yang
/// sama supaya tampilannya identik.
class HifzMurajaahPage extends StatelessWidget {
  /// Nomor halaman mushaf (1–604).
  final int page;

  const HifzMurajaahPage({super.key, required this.page});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.paper,
      body: HifzMurajaahView(
        page: page,
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRouter.dashboardPath),
      ),
    );
  }
}
