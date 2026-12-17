import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../domain/entities/milestone_overlay.dart';
import '../domain/entities/milestone_trophy.dart';
import 'cubit/milestone_cubit.dart';
import 'widgets/trophy_reveal_dialog.dart';

/// Perayaan lencana yang baru terbuka pada response sesi.
///
/// Dipakai bersama oleh `create session` dan `complete schedule`: keduanya
/// membawa blok `milestone` yang bentuknya sama (contract §13.3), jadi tidak
/// ada dua alur perayaan yang perlu dijaga terpisah.
abstract final class MilestoneUnlockPresenter {
  /// Menampilkan seluruh lencana di [overlay] dalam **satu** dialog: lencana
  /// tampil sebagai deret yang bisa digeser, bukan dialog berurutan.
  /// Kode tak dikenal dilewati agar lencana baru dari server tidak membuat
  /// aplikasi crash sebelum katalog ikut diperbarui.
  static Future<void> present(
    BuildContext context,
    MilestoneOverlay? overlay,
  ) async {
    if (overlay == null) return;

    // Progres terbaru langsung masuk ke state Pencapaian (Pengaturan) agar
    // target yang baru tercapai tidak menunggu restart aplikasi.
    context.read<MilestoneCubit?>()?.applyOverlay(overlay);

    if (!overlay.hasUnlocked) return;

    final trophies = overlay.newlyUnlocked
        .map(milestoneTrophyByCode)
        .whereType<MilestoneTrophy>()
        .sortedByTier();
    if (trophies.isEmpty) return;

    await showTrophyCarousel(
      context,
      trophies: trophies,
      achieved: true,
      caption: context.l10n.milestoneAchieved,
    );
  }
}
