import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';

/// Susunan isi dashboard Home, dari atas ke bawah.
///
/// Urutan ini keputusan hierarki, bukan urutan pemanggil: kartu jadwal hari ini
/// tetap yang pertama dibaca, kalender journey duduk persis di bawahnya sebagai
/// konteks waktu, lalu statistik, grup, dan inspirasi.
class HomeDashboardBody extends StatelessWidget {
  final bool hasPlan;
  final bool hasGroup;
  final Widget? emptyState;
  final Widget? planSection;

  /// Pintasan kalender — selalu tepat di bawah jadwal hari ini, di atas
  /// statistik. Ditaruh di sini (bukan di `statsSection`) supaya urutannya
  /// tidak bergantung pada isi blok statistik.
  final Widget? calendarSection;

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
    this.calendarSection,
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
    final hasLeadSection =
        calendarSection != null || hasPlan || groupInvite != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kalender journey di puncak daftar: penanda "hari ini" dibaca
          // sebelum apa pun, termasuk kartu jadwal.
          if (calendarSection != null) ...[calendarSection!],

          if (hasPlan) ...[
            if (calendarSection != null)
              const SizedBox(height: QurafySpacing.space3),
            ?planSection,
          ] else if (groupInvite != null) ...[
            if (calendarSection != null)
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
