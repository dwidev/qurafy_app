import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/chips/qf_chip.dart';
import '../../domain/entities/ramadan_plan_config.dart';
import '../state/ramadan_ui_controller.dart';
import '../widgets/ramadan_ornaments.dart';
import '../widgets/ramadan_status_view.dart';

/// Layar pemilihan dan pengubahan Rencana Khatam Ramadan (`/ramadan/plan`).
///
/// Menyediakan pilihan target 30 juz, 15 juz, 20 halaman/hari, atau kustom,
/// lengkap dengan pratinjau jadwal harian dan perbedaan status belum dimulai
/// vs rencana aktif.
class RamadanPlanPage extends StatefulWidget {
  final RamadanUiController? controller;

  const RamadanPlanPage({super.key, this.controller});

  @override
  State<RamadanPlanPage> createState() => _RamadanPlanPageState();
}

class _RamadanPlanPageState extends State<RamadanPlanPage> {
  late RamadanPlanTargetType _selectedType;
  late int _customPagesPerDay;

  RamadanUiController get _controller =>
      widget.controller ?? RamadanUiController.instance;

  @override
  void initState() {
    super.initState();
    final plan = _controller.profile.plan;
    _selectedType = plan.type;
    _customPagesPerDay = plan.type == RamadanPlanTargetType.custom
        ? plan.pagesPerDay
        : 12;
  }

  /// Menyusun konfigurasi rencana kandidat berdasarkan pilihan pengguna.
  RamadanPlanConfig _buildCandidateConfig() {
    final current = _controller.profile.plan;
    return switch (_selectedType) {
      RamadanPlanTargetType.juz30 => RamadanPlanConfig(
        type: RamadanPlanTargetType.juz30,
        targetJuz: 30,
        pagesPerDay: 20,
        isActive: current.isActive,
        startedAtDay: current.startedAtDay,
      ),
      RamadanPlanTargetType.juz15 => RamadanPlanConfig(
        type: RamadanPlanTargetType.juz15,
        targetJuz: 15,
        pagesPerDay: 10,
        isActive: current.isActive,
        startedAtDay: current.startedAtDay,
      ),
      RamadanPlanTargetType.pages20 => RamadanPlanConfig(
        type: RamadanPlanTargetType.pages20,
        targetJuz: 30,
        pagesPerDay: 20,
        isActive: current.isActive,
        startedAtDay: current.startedAtDay,
      ),
      RamadanPlanTargetType.custom => RamadanPlanConfig(
        type: RamadanPlanTargetType.custom,
        targetJuz: ((_customPagesPerDay * 30) / 20).round().clamp(1, 60),
        pagesPerDay: _customPagesPerDay,
        isActive: current.isActive,
        startedAtDay: current.startedAtDay,
      ),
    };
  }

  /// Menyimpan atau memulai rencana Ramadan di state lokal dan menampilkan
  /// umpan balik singkat.
  void _submitPlan() {
    final wasActive = _controller.profile.plan.isActive;
    final l10n = context.l10n;
    _controller.savePlan(_buildCandidateConfig());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasActive
                ? l10n.ramadanPlanSavedToast
                : l10n.ramadanPlanStartedToast,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          l10n.ramadanPlanTitle,
          style: typography.heading.copyWith(
            fontSize: 17.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.status != RamadanViewStatus.ready) {
            return RamadanStatusView(
              status: _controller.status,
              onRetry: _controller.retry,
            );
          }

          final isActive = _controller.profile.plan.isActive;
          final candidate = _buildCandidateConfig();

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                QurafySpacing.space2,
                QurafySpacing.space4,
                QurafySpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: QurafySpacing.space2,
                    runSpacing: QurafySpacing.space2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      QfChip(
                        label: isActive
                            ? l10n.ramadanPlanActiveBadge
                            : l10n.ramadanPlanNotStartedBadge,
                        variant: isActive
                            ? QfChipVariant.completed
                            : QfChipVariant.neutral,
                        icon: Icon(
                          isActive
                              ? LucideIcons.checkCircle2
                              : LucideIcons.clock,
                          size: 13.0,
                          color: isActive ? colors.accent : colors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  QfSectionLabel(l10n.ramadanPlanChooseTarget),
                  const SizedBox(height: QurafySpacing.space2),
                  _PlanOptionCard(
                    optionKey: const ValueKey('ramadan_plan_option_juz30'),
                    title: l10n.ramadanPlanOption30Juz,
                    subtitle: l10n.ramadanPlanOption30JuzDesc,
                    selected: _selectedType == RamadanPlanTargetType.juz30,
                    onTap: () => setState(
                      () => _selectedType = RamadanPlanTargetType.juz30,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  _PlanOptionCard(
                    optionKey: const ValueKey('ramadan_plan_option_juz15'),
                    title: l10n.ramadanPlanOption15Juz,
                    subtitle: l10n.ramadanPlanOption15JuzDesc,
                    selected: _selectedType == RamadanPlanTargetType.juz15,
                    onTap: () => setState(
                      () => _selectedType = RamadanPlanTargetType.juz15,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  _PlanOptionCard(
                    optionKey: const ValueKey('ramadan_plan_option_pages20'),
                    title: l10n.ramadanPlanOption20Pages,
                    subtitle: l10n.ramadanPlanOption20PagesDesc,
                    selected: _selectedType == RamadanPlanTargetType.pages20,
                    onTap: () => setState(
                      () => _selectedType = RamadanPlanTargetType.pages20,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  _PlanOptionCard(
                    optionKey: const ValueKey('ramadan_plan_option_custom'),
                    title: l10n.ramadanPlanOptionCustom,
                    subtitle: l10n.ramadanPlanOptionCustomDesc,
                    selected: _selectedType == RamadanPlanTargetType.custom,
                    onTap: () => setState(
                      () => _selectedType = RamadanPlanTargetType.custom,
                    ),
                    bottomWidget: _selectedType == RamadanPlanTargetType.custom
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: QurafySpacing.space2),
                              Text(
                                l10n.ramadanPlanCustomPagesLabel(
                                  _customPagesPerDay,
                                ),
                                style: typography.label.copyWith(
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w600,
                                  color: colors.accent,
                                ),
                              ),
                              Slider(
                                value: _customPagesPerDay.toDouble(),
                                min: 2.0,
                                max: 40.0,
                                divisions: 19,
                                activeColor: colors.accent,
                                onChanged: (value) => setState(
                                  () => _customPagesPerDay = value.round(),
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSectionLabel(l10n.ramadanPlanPreviewTitle),
                  const SizedBox(height: QurafySpacing.space2),
                  _DailySchedulePreviewCard(config: candidate),
                  const SizedBox(height: QurafySpacing.space5),
                  QfButton(
                    key: const ValueKey('ramadan_plan_submit_button'),
                    onPressed: _submitPlan,
                    variant: QfButtonVariant.primary,
                    size: QfButtonSize.lg,
                    expand: true,
                    icon: isActive ? LucideIcons.check : LucideIcons.sparkles,
                    label: isActive
                        ? l10n.ramadanPlanSaveButton
                        : l10n.ramadanPlanStartButton,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Kartu pilihan satu preset rencana khatam Ramadan.
class _PlanOptionCard extends StatelessWidget {
  final Key optionKey;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? bottomWidget;

  const _PlanOptionCard({
    required this.optionKey,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.bottomWidget,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      key: optionKey,
      onTap: onTap,
      radius: 16.0,
      color: selected ? colors.accentFaint : colors.surface,
      border: Border.all(
        color: selected ? colors.accent : colors.edgeSoft,
        width: selected ? 1.5 : 1.0,
      ),
      padding: QurafySpacing.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: typography.body.copyWith(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      subtitle,
                      style: typography.caption.copyWith(
                        fontSize: 12.0,
                        color: colors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Icon(
                selected ? LucideIcons.checkCircle2 : LucideIcons.circle,
                size: 20.0,
                color: selected ? colors.accent : colors.faint,
              ),
            ],
          ),
          ?bottomWidget,
        ],
      ),
    );
  }
}

/// Kartu pratinjau pembagian porsi bacaan harian dalam suasana zamrud gelap.
class _DailySchedulePreviewCard extends StatelessWidget {
  final RamadanPlanConfig config;

  const _DailySchedulePreviewCard({required this.config});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final l10n = context.l10n;
    const warmCream = Color(0xFFFFFBF0);
    final ornament = RamadanOrnamentPalette.of(context);

    final subuhPages = (config.pagesPerDay * 0.4).round().clamp(
      1,
      config.pagesPerDay,
    );
    final dzuhurPages = (config.pagesPerDay * 0.3).round().clamp(
      1,
      config.pagesPerDay,
    );
    final maghribPages = (config.pagesPerDay - subuhPages - dzuhurPages).clamp(
      0,
      config.pagesPerDay,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(20.0),
      child: QfPlanSurface(
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            const Positioned.fill(
              child: RamadanHeroOrnamentBackground(onDarkSurface: true),
            ),
            Padding(
              padding: QurafySpacing.all4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const KetupatMark(
                        size: 20.0,
                        primaryColor: Color(0xFF4ADE80),
                        secondaryColor: Color(0xFF15803D),
                        weaveColor: Color(0xFFF6C453),
                      ),
                      const SizedBox(width: QurafySpacing.space2),
                      Expanded(
                        child: Text(
                          l10n.ramadanPlanPreviewSummary(
                            config.pagesPerDay,
                            config.totalTargetPages,
                            config.estimatedJuz,
                          ),
                          style: typography.body.copyWith(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            color: warmCream,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  _ScheduleSlotRow(
                    icon: LucideIcons.sunrise,
                    slotLabel: l10n.ramadanPlanSlotSubuh,
                    pagesLabel: l10n.ramadanPlanSlotPages(subuhPages),
                    accentColor: ornament.star,
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  _ScheduleSlotRow(
                    icon: LucideIcons.sunMedium,
                    slotLabel: l10n.ramadanPlanSlotDzuhur,
                    pagesLabel: l10n.ramadanPlanSlotPages(dzuhurPages),
                    accentColor: ornament.star,
                  ),
                  if (maghribPages > 0) ...[
                    const SizedBox(height: QurafySpacing.space2),
                    _ScheduleSlotRow(
                      icon: LucideIcons.moonStar,
                      slotLabel: l10n.ramadanPlanSlotMaghrib,
                      pagesLabel: l10n.ramadanPlanSlotPages(maghribPages),
                      accentColor: ornament.star,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris satu slot waktu bacaan di dalam kartu pratinjau jadwal harian.
class _ScheduleSlotRow extends StatelessWidget {
  final IconData icon;
  final String slotLabel;
  final String pagesLabel;
  final Color accentColor;

  const _ScheduleSlotRow({
    required this.icon,
    required this.slotLabel,
    required this.pagesLabel,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    const warmCream = Color(0xFFFFFBF0);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: QurafySpacing.space2,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15.0, color: accentColor),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              slotLabel,
              style: typography.caption.copyWith(
                fontSize: 12.0,
                color: warmCream.withValues(alpha: 0.90),
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Text(
            pagesLabel,
            style: typography.label.copyWith(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: warmCream,
            ),
          ),
        ],
      ),
    );
  }
}
