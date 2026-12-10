import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';

/// Menampilkan overlay lencana Pro sekali per sesi.
///
/// Server hanya mengirim `newlyUnlocked` pada verifikasi yang benar-benar
/// memberi lencana (pembayaran pertama, bukan trial; restore tidak mengirim
/// ulang) dan selama belum di-acknowledge. Gerbang ini mencegah tampil dobel
/// karena respons bisa datang dari dua jalur sekaligus: verifikasi cubit /
/// reconciler dan fetch entitlement.
abstract final class ProTrophyPresenter {
  static const String firstProMemberCode = 'first_pro_member';

  static final Set<String> _shown = {};

  /// `true` selama overlay sedang tampil, supaya overlay tidak menumpuk.
  static bool _showing = false;

  @visibleForTesting
  static void reset() {
    _shown.clear();
    _showing = false;
  }

  @visibleForTesting
  static bool get isShowing => _showing;

  @visibleForTesting
  static void debugSetShowing(bool value) => _showing = value;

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

  /// Mengklaim lalu menandai overlay sedang tampil.
  ///
  /// Overlay yang sedang tampil membuat panggilan berikutnya dilewati **tanpa**
  /// mengklaim, sehingga kodenya tetap menunggu di server untuk fetch berikutnya.
  @visibleForTesting
  static bool tryBegin(List<String> newlyUnlocked) {
    if (_showing) return false;
    if (!claim(newlyUnlocked)) return false;
    _showing = true;
    return true;
  }

  /// Menampilkan overlay untuk [newlyUnlocked].
  ///
  /// Mengembalikan `true` bila carousel benar-benar tampil lalu ditutup.
  static Future<bool> present(
    BuildContext context,
    List<String> newlyUnlocked,
  ) async {
    if (!context.mounted) return false;
    if (!tryBegin(newlyUnlocked)) return false;

    try {
      final trophy = milestoneTrophyByCode(firstProMemberCode);
      if (trophy == null) return false;

      await showTrophyCarousel(
        context,
        trophies: [trophy],
        achieved: true,
        caption: context.l10n.proTrophyCaption,
        description: context.l10n.proTrophyDescription,
      );
      return true;
    } finally {
      _showing = false;
    }
  }
}
