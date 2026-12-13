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
  /// `true` hanya sekali per kode per sesi dan hanya untuk kode yang ada di
  /// katalog trophy lokal (Pro maupun Pendukung Qurafy).
  @visibleForTesting
  static bool claim(List<String> newlyUnlocked) {
    final known = newlyUnlocked
        .where((code) => milestoneTrophyByCode(code) != null)
        .where((code) => !_shown.contains(code))
        .toList();
    if (known.isEmpty) return false;
    _shown.addAll(known);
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
      final trophies = [
        for (final code in newlyUnlocked)
          if (milestoneTrophyByCode(code) != null) milestoneTrophyByCode(code)!,
      ];
      if (trophies.isEmpty) return false;

      final isPro = newlyUnlocked.contains(firstProMemberCode);
      await showTrophyCarousel(
        context,
        trophies: trophies,
        achieved: true,
        caption: isPro
            ? context.l10n.proTrophyCaption
            : context.l10n.subSupportBadgeTitle,
        description: isPro
            ? context.l10n.proTrophyDescription
            : context.l10n.subSupportBadgeDesc,
      );
      return true;
    } finally {
      _showing = false;
    }
  }
}
