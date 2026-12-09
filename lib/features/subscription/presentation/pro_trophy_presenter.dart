import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';

/// Menampilkan overlay lencana Pro sekali per sesi.
///
/// Server hanya mengirim `newlyUnlocked` pada verifikasi yang benar-benar
/// memberi lencana (pembayaran pertama, bukan trial; restore tidak mengirim
/// ulang). Gerbang ini mencegah tampil dobel karena verifikasi bisa datang
/// dari dua jalur sekaligus: cubit halaman dan reconciler aplikasi.
abstract final class ProTrophyPresenter {
  static const String firstProMemberCode = 'first_pro_member';

  static final Set<String> _shown = {};

  @visibleForTesting
  static void reset() => _shown.clear();

  /// Mengklaim hak menampilkan overlay untuk [newlyUnlocked].
  ///
  /// `true` hanya sekali per sesi dan hanya bila daftar memuat kode Pro.
  @visibleForTesting
  static bool claim(List<String> newlyUnlocked) {
    if (!newlyUnlocked.contains(firstProMemberCode)) return false;
    if (_shown.contains(firstProMemberCode)) return false;
    _shown.add(firstProMemberCode);
    return true;
  }

  static Future<void> present(
    BuildContext context,
    List<String> newlyUnlocked,
  ) async {
    if (!context.mounted) return;
    if (!claim(newlyUnlocked)) return;

    final trophy = milestoneTrophyByCode(firstProMemberCode);
    if (trophy == null) return;

    await showTrophyCarousel(
      context,
      trophies: [trophy],
      achieved: true,
      caption: context.l10n.proTrophyCaption,
      description: context.l10n.proTrophyDescription,
    );
  }
}
