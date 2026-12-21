import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/widgets/trophy_badge.dart';

/// Pilihan jalur rencana tilawah Ramadan pada halaman buat rencana (UI-only).
enum RamadanPlanOption {
  /// Target menuntaskan 30 juz selama bulan Ramadan (30 hari).
  duringRamadan(durationDays: 30, badgeCode: 'ramadan_khatam_2027'),

  /// Target khatam setelah Ramadan (60-90 hari) sambil menjaga kebiasaan
  /// tilawah harian selama Ramadan.
  afterRamadan(durationDays: 90, badgeCode: 'ramadan_presence_2027');

  final int durationDays;
  final String badgeCode;

  const RamadanPlanOption({
    required this.durationDays,
    required this.badgeCode,
  });
}

/// Seksi integrasi konteks Ramadan di dalam [CreatePlanPage].
///
/// Menyajikan dua opsi rencana bergaya kartu radio datar dengan garis tepi
/// emas redup, ringkasan target + pratinjau jadwal harian singkat, serta
/// pratinjau lencana [TrophyBadge] yang akan diraih tanpa mengubah alur submit
/// pembuatan rencana yang sudah ada.
class RamadanCreatePlanSection extends StatelessWidget {
  static const Key optionDuringKey = ValueKey('ramadan_plan_option_during');
  static const Key optionAfterKey = ValueKey('ramadan_plan_option_after');
  static const Key summaryKey = ValueKey('ramadan_plan_summary');
  static const Key badgeKey = ValueKey('ramadan_plan_badge');

  final RamadanPlanOption selectedOption;
  final ValueChanged<RamadanPlanOption> onOptionChanged;

  const RamadanCreatePlanSection({
    super.key,
    required this.selectedOption,
    required this.onOptionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final duringTrophy = milestoneTrophyByCode(
      RamadanPlanOption.duringRamadan.badgeCode,
    );
    final afterTrophy = milestoneTrophyByCode(
      RamadanPlanOption.afterRamadan.badgeCode,
    );

    return QfSurfaceCard(
      radius: 20.0,
      color: colors.surface,
      border: Border.all(color: ornament.goldBorder, width: 1.0),
      shadow: const [],
      padding: const EdgeInsets.all(18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const RamadanBrandMark(size: 13.0),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: Text(
                  l10n.ramadanCreateSectionTitle,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            l10n.ramadanCreatePromptCopy,
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          _RamadanOptionCard(
            optionKey: optionDuringKey,
            title: l10n.ramadanCreateOptionDuringTitle,
            meta: l10n.ramadanCreateOptionDuringMeta,
            badgeTitle: l10n.ramadanCollectionKhatamTitle,
            trophy: duringTrophy,
            isSelected: selectedOption == RamadanPlanOption.duringRamadan,
            onTap: () => onOptionChanged(RamadanPlanOption.duringRamadan),
          ),
          const SizedBox(height: QurafySpacing.space2),
          _RamadanOptionCard(
            optionKey: optionAfterKey,
            title: l10n.ramadanCreateOptionAfterTitle,
            meta: l10n.ramadanCreateOptionAfterMeta,
            badgeTitle: l10n.ramadanCollectionPresenceTitle,
            trophy: afterTrophy,
            isSelected: selectedOption == RamadanPlanOption.afterRamadan,
            onTap: () => onOptionChanged(RamadanPlanOption.afterRamadan),
          ),
          const SizedBox(height: QurafySpacing.space4),
          _RamadanPlanPreviewSummary(selectedOption: selectedOption),
          const SizedBox(height: QurafySpacing.space3),
          _RamadanRewardBadgeCard(
            selectedOption: selectedOption,
            trophy: selectedOption == RamadanPlanOption.duringRamadan
                ? duringTrophy
                : afterTrophy,
          ),
        ],
      ),
    );
  }
}

/// Kartu pilihan radio datar yang dapat disentuh (minimal 48dp) untuk memilih
/// jalur khatam selama atau setelah Ramadan.
class _RamadanOptionCard extends StatelessWidget {
  final Key optionKey;
  final String title;
  final String meta;
  final String badgeTitle;
  final MilestoneTrophy? trophy;
  final bool isSelected;
  final VoidCallback onTap;

  const _RamadanOptionCard({
    required this.optionKey,
    required this.title,
    required this.meta,
    required this.badgeTitle,
    required this.trophy,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final idleBorder = isDark ? colors.edge : colors.edgeSoft;

    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: '$title, $meta, $badgeTitle',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14.0),
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected ? colors.accentFaint : colors.paper,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: isSelected ? colors.accent : idleBorder,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: InkWell(
            key: optionKey,
            onTap: onTap,
            borderRadius: BorderRadius.circular(14.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 12.0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2.0),
                      child: _RadioDot(
                        isSelected: isSelected,
                        activeColor: colors.accent,
                        inactiveColor: colors.faint,
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: typography.body.copyWith(
                              color: colors.ink,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 3.0),
                          Text(
                            meta,
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 12.0,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 6.0),
                          Row(
                            children: [
                              Icon(
                                LucideIcons.award,
                                size: 13.0,
                                color: ornament.gold,
                              ),
                              const SizedBox(width: 5.0),
                              Expanded(
                                child: Text(
                                  badgeTitle,
                                  style: typography.caption.copyWith(
                                    color: colors.body,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (trophy != null) ...[
                      const SizedBox(width: QurafySpacing.space2),
                      ExcludeSemantics(
                        child: TrophyBadge(
                          target: trophy!.target,
                          tier: trophy!.tier,
                          achieved: true,
                          size: 32.0,
                          shape: trophy!.shape,
                          icon: trophy!.icon,
                          customLabel: trophy!.customLabel,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Indikator radio bundar minimal dengan titik pusat ketika terpilih.
class _RadioDot extends StatelessWidget {
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;

  const _RadioDot({
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20.0,
      height: 20.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? activeColor : inactiveColor,
          width: isSelected ? 1.8 : 1.2,
        ),
      ),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: isSelected ? 10.0 : 0.0,
          height: isSelected ? 10.0 : 0.0,
          decoration: BoxDecoration(shape: BoxShape.circle, color: activeColor),
        ),
      ),
    );
  }
}

/// Kartu ringkasan target dan pratinjau pembagian jadwal harian singkat
/// sesuai opsi Ramadan yang dipilih.
class _RamadanPlanPreviewSummary extends StatelessWidget {
  final RamadanPlanOption selectedOption;

  const _RamadanPlanPreviewSummary({required this.selectedOption});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDuring = selectedOption == RamadanPlanOption.duringRamadan;
    final subuhPages = isDuring ? 8 : 4;
    final dzuhurPages = isDuring ? 6 : 3;
    final maghribPages = isDuring ? 6 : 3;

    return Container(
      key: RamadanCreatePlanSection.summaryKey,
      width: double.infinity,
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: ornament.goldBorder, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.ramadanCreateSummaryTitle,
            style: typography.label.copyWith(
              color: colors.ink,
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            isDuring
                ? l10n.ramadanCreateSummaryDuringTarget
                : l10n.ramadanCreateSummaryAfterTarget,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
              height: 1.4,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          _DailySlotPreviewRow(
            icon: LucideIcons.sunrise,
            slotLabel: l10n.ramadanPlanSlotSubuh,
            pagesLabel: l10n.ramadanPlanSlotPages(subuhPages),
          ),
          const SizedBox(height: 6.0),
          _DailySlotPreviewRow(
            icon: LucideIcons.sunMedium,
            slotLabel: l10n.ramadanPlanSlotDzuhur,
            pagesLabel: l10n.ramadanPlanSlotPages(dzuhurPages),
          ),
          const SizedBox(height: 6.0),
          _DailySlotPreviewRow(
            icon: LucideIcons.moonStar,
            slotLabel: l10n.ramadanPlanSlotMaghrib,
            pagesLabel: l10n.ramadanPlanSlotPages(maghribPages),
          ),
        ],
      ),
    );
  }
}

/// Satu baris pratinjau porsi bacaan harian berdasarkan waktu sholat.
class _DailySlotPreviewRow extends StatelessWidget {
  final IconData icon;
  final String slotLabel;
  final String pagesLabel;

  const _DailySlotPreviewRow({
    required this.icon,
    required this.slotLabel,
    required this.pagesLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final ornament = RamadanOrnamentPalette.of(context);

    return Row(
      children: [
        Icon(icon, size: 14.0, color: ornament.gold),
        const SizedBox(width: QurafySpacing.space2),
        Expanded(
          child: Text(
            slotLabel,
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 12.0,
            ),
          ),
        ),
        const SizedBox(width: QurafySpacing.space2),
        Text(
          pagesLabel,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Pratinjau lencana Ramadan yang akan diraih sesuai opsi terpilih.
class _RamadanRewardBadgeCard extends StatelessWidget {
  final RamadanPlanOption selectedOption;
  final MilestoneTrophy? trophy;

  const _RamadanRewardBadgeCard({
    required this.selectedOption,
    required this.trophy,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDuring = selectedOption == RamadanPlanOption.duringRamadan;
    final badgeTitle = isDuring
        ? l10n.ramadanCollectionKhatamTitle
        : l10n.ramadanCollectionPresenceTitle;
    final badgeDesc = isDuring
        ? l10n.ramadanCreateBadgeDuringDesc
        : l10n.ramadanCreateBadgeAfterDesc;

    return Container(
      key: RamadanCreatePlanSection.badgeKey,
      width: double.infinity,
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: ornament.goldSoft,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: ornament.goldBorder, width: 1.0),
      ),
      child: Row(
        children: [
          if (trophy != null) ...[
            TrophyBadge(
              target: trophy!.target,
              tier: trophy!.tier,
              achieved: true,
              size: 40.0,
              shape: trophy!.shape,
              icon: trophy!.icon,
              customLabel: trophy!.customLabel,
            ),
            const SizedBox(width: QurafySpacing.space3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.ramadanCreateBadgeLabel,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  badgeTitle,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  badgeDesc,
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 12.0,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
