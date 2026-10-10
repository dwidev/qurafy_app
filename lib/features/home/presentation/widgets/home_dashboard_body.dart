import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';

/// Susunan isi dashboard Home untuk **empat kondisi** data.
///
/// Widget ini sengaja murni: ia hanya mengatur apa yang tampil, bukan dari mana
/// datanya datang. Karena itu seluruh kondisi bisa diuji tanpa DI maupun bloc —
/// sesuatu yang tak mungkin bila logikanya menempel di [HomePage].
///
/// | plan | group | yang tampil                                    |
/// |------|-------|------------------------------------------------|
/// |  ✗   |  ✗    | [emptyState] — fresh user, ajakan buat plan    |
/// |  ✓   |  ✗    | [planSection] + [groupCard]                     |
/// |  ✗   |  ✓    | [groupInvite] + [groupCard] + [statsSection]    |
/// |  ✓   |  ✓    | [planSection] + [groupCard] + [statsSection]    |
///
/// Dashboard dirancang bersih tanpa label seksi kaku ("Hari Ini", "Khatam Bareng",
/// "Statistik"), sehingga antarmuka mengalir tenang dari kartu rencana personal,
/// kelompok, hingga pintasan analitik dan penutup inspirasi.
class HomeDashboardBody extends StatelessWidget {
  final bool hasPlan;
  final bool hasGroup;

  /// Ajakan membuat plan personal saat tak ada plan — dipakai di kondisi ✗plan.
  /// Di kondisi tanpa plan tanpa grup, [emptyState] yang tampil, bukan ini.
  final Widget? emptyState;

  /// Kartu plan personal + ringkasan harian (hanya relevan saat [hasPlan]).
  final Widget? planSection;

  /// Ajakan membuat plan personal saat sudah punya grup tetapi belum punya
  /// plan sendiri (kondisi ✗plan ✓group).
  final Widget? groupInvite;

  /// Kartu Khatam Bareng, selalu tampil saat [hasGroup].
  final Widget? groupCard;

  /// Statistik + kartu ayat. Hanya tampil saat [hasPlan] atau [hasGroup].
  final Widget? statsSection;

  /// Kutipan ayat sebagai penutup. Tampil bersamaan dengan [statsSection].
  final Widget? inspiration;

  const HomeDashboardBody({
    super.key,
    required this.hasPlan,
    required this.hasGroup,
    this.emptyState,
    this.planSection,
    this.groupInvite,
    this.groupCard,
    this.statsSection,
    this.inspiration,
  });

  @override
  Widget build(BuildContext context) {
    // Kondisi A: benar-benar kosong. Tak ada plan, tak ada grup.
    if (!hasPlan && !hasGroup) {
      return emptyState ?? const SizedBox.shrink();
    }

    final showsStats = statsSection != null || inspiration != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Plan Personal / Ajakan Plan ────────────────────────────
          if (hasPlan) ...[
            ?planSection,
          ] else if (groupInvite != null) ...[
            // Kondisi C: ada grup, tak ada plan personal.
            groupInvite!,
          ],

          // ── 2. Statistik ─────────────────────────────────────────────
          if (showsStats) ...[
            if (hasPlan || groupInvite != null)
              const SizedBox(height: QurafySpacing.space4),
            ?statsSection,
          ],

          // ── 3. Khatam Bareng ──────────────────────────────────────────
          if (groupCard != null) ...[
            if (hasPlan || groupInvite != null || showsStats)
              const SizedBox(height: QurafySpacing.space4),
            groupCard!,
          ],

          // ── 4. Inspirasi ─────────────────────────────────────────────
          if (inspiration != null) ...[
            if (hasPlan ||
                groupInvite != null ||
                showsStats ||
                groupCard != null)
              const SizedBox(height: QurafySpacing.space4),
            inspiration!,
          ],

          const SizedBox(height: QurafySpacing.space6),
        ],
      ),
    );
  }
}
