import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';

/// Susunan isi dashboard Home, dari atas ke bawah.
///
/// Urutan ini keputusan hierarki, bukan urutan pemanggil: pintasan Jadwal/Habit
/// paling atas sebagai akses cepat, lalu kartu jadwal hari ini, statistik, grup,
/// dan inspirasi.
class HomeDashboardBody extends StatelessWidget {
  final bool hasPlan;
  final bool hasGroup;
  final Widget? emptyState;
  final Widget? shortcutSection;
  final Widget? menuSection;
  final Widget? planSection;
  final Widget? groupInvite;
  final Widget? groupCard;
  final Widget? statsSection;
  final Widget? inspiration;

  /// Baris status haid (hanya tampil saat sedang haid). Tidak menempati ruang
  /// saat kosong, jadi boleh selalu diisi.
  final Widget? haidBanner;

  /// Banner ringkas Mode Ramadan (hanya tampil saat pratinjau Ramadan aktif).
  final Widget? ramadanBanner;

  const HomeDashboardBody({
    super.key,
    required this.hasPlan,
    required this.hasGroup,
    this.emptyState,
    this.shortcutSection,
    this.menuSection,
    this.planSection,
    this.groupInvite,
    this.groupCard,
    this.statsSection,
    this.inspiration,
    this.haidBanner,
    this.ramadanBanner,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasPlan && !hasGroup) {
      return emptyState ?? const SizedBox.shrink();
    }

    final showsStats = statsSection != null || inspiration != null;

    // Section mana pun yang muncul sebelum sebuah blok menentukan apakah blok
    // itu perlu didahului jarak. Dihitung sekali supaya menambah section baru
    // tidak perlu mengubah semua kondisi di bawah.
    final hasLeadSection =
        shortcutSection != null ||
        menuSection != null ||
        hasPlan ||
        groupInvite != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status haid diletakkan paling atas: satu-satunya hal di beranda
          // yang mengubah apa yang ditagih hari ini.
          ?haidBanner,
          ?ramadanBanner,

          // Menu pintasan duduk paling atas: satu kartu per tujuan.
          if (menuSection != null) ...[menuSection!],

          // Kartu Jadwal & Habit menyusul, punya section sendiri agar tidak
          // menyatu dengan kartu lain.
          if (shortcutSection != null) ...[
            if (menuSection != null)
              const SizedBox(height: QurafySpacing.space3),
            shortcutSection!,
          ],

          if (hasPlan) ...[
            if (shortcutSection != null || menuSection != null)
              const SizedBox(height: QurafySpacing.space3),
            ?planSection,
          ] else if (groupInvite != null) ...[
            if (shortcutSection != null || menuSection != null)
              const SizedBox(height: QurafySpacing.space3),
            groupInvite!,
          ],

          if (showsStats) ...[
            if (hasLeadSection || groupCard != null)
              const SizedBox(height: QurafySpacing.space4),
            ?statsSection,
          ],

          if (groupCard != null) ...[
            if (hasLeadSection) const SizedBox(height: QurafySpacing.space4),
            groupCard!,
          ],

          if (inspiration != null) ...[
            if (hasLeadSection || showsStats || groupCard != null)
              const SizedBox(height: QurafySpacing.space4),
            inspiration!,
          ],

          const SizedBox(height: QurafySpacing.space6),
        ],
      ),
    );
  }
}
