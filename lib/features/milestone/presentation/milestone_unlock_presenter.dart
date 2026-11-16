import 'package:flutter/widgets.dart';

import '../domain/entities/milestone_overlay.dart';
import '../domain/entities/milestone_trophy.dart';
import 'widgets/trophy_reveal_dialog.dart';

/// Perayaan lencana yang baru terbuka pada response sesi.
///
/// Dipakai bersama oleh `create session` dan `complete schedule`: keduanya
/// membawa blok `milestone` yang bentuknya sama (contract §13.3), jadi tidak
/// ada dua alur perayaan yang perlu dijaga terpisah.
abstract final class MilestoneUnlockPresenter {
  /// Menampilkan satu per satu lencana di [overlay], urut katalog server.
  /// Kode tak dikenal dilewati agar lencana baru dari server tidak membuat
  /// aplikasi crash sebelum katalog ikut diperbarui.
  static Future<void> present(
    BuildContext context,
    MilestoneOverlay? overlay,
  ) async {
    if (overlay == null || !overlay.hasUnlocked) return;

    for (final code in overlay.newlyUnlocked) {
      final trophy = milestoneTrophyByCode(code);
      if (trophy == null) continue;
      if (!context.mounted) return;

      await showTrophyReveal(
        context,
        trophy: trophy,
        achieved: true,
        caption: 'Tercapai',
      );
    }
  }
}
