import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';

/// Susunan isi dashboard Home, dari atas ke bawah.
///
/// Urutan ini keputusan hierarki, bukan urutan pemanggil: kartu jadwal hari ini
/// yang pertama dibaca, lalu statistik, grup, dan inspirasi.
class HomeDashboardBody extends StatelessWidget {
  final bool hasPlan;
  final bool hasGroup;
  final Widget? emptyState;
  final Widget? planSection;
  final Widget? groupInvite;
  final Widget? groupCard;
  final Widget? statsSection;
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
    if (!hasPlan && !hasGroup) {
      return emptyState ?? const SizedBox.shrink();
    }

    final showsStats = statsSection != null || inspiration != null;

    // Section mana pun yang muncul sebelum sebuah blok menentukan apakah blok
    // itu perlu didahului jarak. Dihitung sekali supaya menambah section baru
    // tidak perlu mengubah semua kondisi di bawah.
    final hasLeadSection = hasPlan || groupInvite != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasPlan) ...[
            ?planSection,
          ] else if (groupInvite != null) ...[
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
