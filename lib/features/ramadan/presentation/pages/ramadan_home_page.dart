import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/ramadan_day_record.dart';
import '../../domain/entities/ramadan_progress_profile.dart';
import '../state/ramadan_ui_controller.dart';
import '../widgets/ramadan_check_in_tile.dart';
import '../widgets/ramadan_ornaments.dart';
import '../widgets/ramadan_status_view.dart';

/// Halaman utama Mode Ramadan 1448 H (`/ramadan`).
///
/// Menampilkan banner hari ke-N Ramadan, hitung mundur dan progres target
/// khatam, akses cepat check-in harian, ringkasan streak istiqamah, serta
/// pintu menuju seluruh layar Mode Ramadan.
class RamadanHomePage extends StatelessWidget {
  final RamadanUiController? controller;

  const RamadanHomePage({super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    final resolvedController = controller ?? RamadanUiController.instance;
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
          l10n.ramadanTitle,
          style: typography.heading.copyWith(
            fontSize: 17.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
        actions: [
          IconButton(
            tooltip: l10n.ramadanSettingsTitle,
            icon: Icon(LucideIcons.slidersHorizontal, color: colors.ink),
            onPressed: () => context.push(AppRouter.ramadanSettingsPath),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: resolvedController,
        builder: (context, _) {
          if (resolvedController.status != RamadanViewStatus.ready) {
            return RamadanStatusView(
              status: resolvedController.status,
              onRetry: resolvedController.retry,
            );
          }

          final profile = resolvedController.profile;
          final today = profile.todayRecord;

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
                  _RamadanHeroCard(
                    profile: profile,
                    onPlanTap: () => context.push(AppRouter.ramadanPlanPath),
                    onHubTap: () => context.push(AppRouter.ramadanHubPath),
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSectionLabel(l10n.ramadanTodaySectionTitle),
                  const SizedBox(height: QurafySpacing.space2),
                  _TodayQuickCheckInCard(
                    profile: profile,
                    today: today,
                    onToggle: resolvedController.toggleTodayCheckIn,
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  _StreakSummaryCard(
                    profile: profile,
                    onCalendarTap: () =>
                        context.push(AppRouter.ramadanCalendarPath),
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSectionLabel(l10n.ramadanShortcutsTitle),
                  const SizedBox(height: QurafySpacing.space2),
                  _RamadanShortcutsCard(
                    onHubTap: () => context.push(AppRouter.ramadanHubPath),
                    onCalendarTap: () =>
                        context.push(AppRouter.ramadanCalendarPath),
                    onCollectionTap: () =>
                        context.push(AppRouter.ramadanCollectionPath),
                    onShareTap: () => context.push(AppRouter.ramadanSharePath),
                    onSettingsTap: () =>
                        context.push(AppRouter.ramadanSettingsPath),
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

/// Kartu hero utama Mode Ramadan dengan ornamen lentera, bulan sabit, bintang,
/// ketupat, serta progres target khatam dan tombol CTA utama.
class _RamadanHeroCard extends StatelessWidget {
  final RamadanProgressProfile profile;
  final VoidCallback onPlanTap;
  final VoidCallback onHubTap;

  const _RamadanHeroCard({
    required this.profile,
    required this.onPlanTap,
    required this.onHubTap,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final l10n = context.l10n;
    const warmCream = Color(0xFFFFFBF0);
    const softGold = Color(0xFFF6C453);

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
              padding: QurafySpacing.all5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: QurafySpacing.space2,
                    runSpacing: QurafySpacing.space1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10.0,
                          vertical: 5.0,
                        ),
                        decoration: BoxDecoration(
                          color: softGold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999.0),
                          border: Border.all(
                            color: softGold.withValues(alpha: 0.42),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const KetupatMark(
                              size: 14.0,
                              primaryColor: Color(0xFF4ADE80),
                              secondaryColor: Color(0xFF15803D),
                              weaveColor: softGold,
                            ),
                            const SizedBox(width: 6.0),
                            Flexible(
                              child: Text(
                                l10n.ramadanDayBadge(profile.currentDay),
                                style: typography.caption.copyWith(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w600,
                                  color: warmCream,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  Text(
                    l10n.ramadanJuzProgress(
                      profile.completedJuz,
                      profile.plan.targetJuz,
                    ),
                    style: typography.fontVoice.copyWith(
                      fontSize: 26.0,
                      fontWeight: FontWeight.w600,
                      color: warmCream,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space1),
                  Text(
                    '${l10n.ramadanPagesProgress(profile.completedPages)} · ${l10n.ramadanRemainingDays(profile.remainingDays)}',
                    style: typography.body.copyWith(
                      fontSize: 13.0,
                      color: warmCream.withValues(alpha: 0.82),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  QfProgressBar(
                    value: profile.progressRatio,
                    height: 8.0,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF34D399), softGold],
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  QfButton(
                    key: const ValueKey('ramadan_home_plan_cta'),
                    onPressed: onPlanTap,
                    variant: QfButtonVariant.light,
                    size: QfButtonSize.md,
                    expand: true,
                    icon: LucideIcons.bookOpen,
                    label: profile.plan.isActive
                        ? l10n.ramadanReviewPlanCta
                        : l10n.ramadanStartPlanCta,
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const ValueKey('ramadan_home_hub_cta'),
                      onPressed: onHubTap,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: warmCream,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            QurafySpacing.radiusMd,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14.0,
                          vertical: 10.0,
                        ),
                      ),
                      icon: const Icon(LucideIcons.layoutGrid, size: 16.0),
                      label: Text(
                        l10n.ramadanOpenHubCta,
                        style: typography.label.copyWith(
                          fontSize: 13.0,
                          color: warmCream,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu ringkasan hari ini dengan target halaman serta tombol check-in cepat
/// untuk Tilawah, Puasa, dan Tarawih.
class _TodayQuickCheckInCard extends StatelessWidget {
  final RamadanProgressProfile profile;
  final RamadanDayRecord today;
  final ValueChanged<RamadanCheckInType> onToggle;

  const _TodayQuickCheckInCard({
    required this.profile,
    required this.today,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return QfSurfaceCard(
      padding: QurafySpacing.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const RamadanCompactMotif(size: 32.0),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.ramadanQuickCheckInTitle,
                      style: typography.body.copyWith(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      l10n.ramadanTodayTargetPages(profile.plan.pagesPerDay),
                      style: typography.caption.copyWith(
                        fontSize: 12.0,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          RamadanCheckInTile(
            toggleKey: const ValueKey('ramadan_home_checkin_tilawah'),
            title: l10n.ramadanCheckTilawah,
            subtitle: l10n.ramadanCheckTilawahDesc,
            icon: LucideIcons.bookOpenCheck,
            checked: today.tilawahDone,
            onTap: () => onToggle(RamadanCheckInType.tilawah),
          ),
          const SizedBox(height: QurafySpacing.space2),
          RamadanCheckInTile(
            toggleKey: const ValueKey('ramadan_home_checkin_puasa'),
            title: l10n.ramadanCheckPuasa,
            subtitle: l10n.ramadanCheckPuasaDesc,
            icon: LucideIcons.sunMedium,
            checked: today.puasaDone,
            onTap: () => onToggle(RamadanCheckInType.puasa),
          ),
          const SizedBox(height: QurafySpacing.space2),
          RamadanCheckInTile(
            toggleKey: const ValueKey('ramadan_home_checkin_tarawih'),
            title: l10n.ramadanCheckTarawih,
            subtitle: l10n.ramadanCheckTarawihDesc,
            icon: LucideIcons.moonStar,
            checked: today.tarawihDone,
            onTap: () => onToggle(RamadanCheckInType.tarawih),
          ),
        ],
      ),
    );
  }
}

/// Kartu ringkasan streak istiqamah dengan ornamen ketupat hangat.
class _StreakSummaryCard extends StatelessWidget {
  final RamadanProgressProfile profile;
  final VoidCallback onCalendarTap;

  const _StreakSummaryCard({
    required this.profile,
    required this.onCalendarTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);

    return QfSurfaceCard(
      onTap: onCalendarTap,
      padding: QurafySpacing.all4,
      border: Border.all(color: ornament.goldBorder, width: 1.0),
      child: Row(
        children: [
          Container(
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(
              color: ornament.goldSoft,
              borderRadius: BorderRadius.circular(14.0),
            ),
            alignment: Alignment.center,
            child: const KetupatMark(size: 28.0),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.ramadanStreakTitle,
                  style: typography.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  l10n.ramadanStreakDays(profile.streakDays),
                  style: typography.heading.copyWith(
                    fontSize: 17.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  l10n.ramadanStreakCaption,
                  style: typography.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Icon(LucideIcons.chevronRight, size: 18.0, color: colors.faint),
        ],
      ),
    );
  }
}

/// Daftar pintasan rapi menuju seluruh layar turunan Mode Ramadan 1448 H.
class _RamadanShortcutsCard extends StatelessWidget {
  final VoidCallback onHubTap;
  final VoidCallback onCalendarTap;
  final VoidCallback onCollectionTap;
  final VoidCallback onShareTap;
  final VoidCallback onSettingsTap;

  const _RamadanShortcutsCard({
    required this.onHubTap,
    required this.onCalendarTap,
    required this.onCollectionTap,
    required this.onShareTap,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    final items = [
      (
        LucideIcons.sparkles,
        l10n.ramadanShortcutHub,
        l10n.ramadanShortcutHubDesc,
        onHubTap,
      ),
      (
        LucideIcons.calendarDays,
        l10n.ramadanShortcutCalendar,
        l10n.ramadanShortcutCalendarDesc,
        onCalendarTap,
      ),
      (
        LucideIcons.award,
        l10n.ramadanShortcutCollection,
        l10n.ramadanShortcutCollectionDesc,
        onCollectionTap,
      ),
      (
        LucideIcons.share2,
        l10n.ramadanShortcutShare,
        l10n.ramadanShortcutShareDesc,
        onShareTap,
      ),
      (
        LucideIcons.settings2,
        l10n.ramadanShortcutSettings,
        l10n.ramadanShortcutSettingsDesc,
        onSettingsTap,
      ),
    ];

    return QfSurfaceCard(
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            _ShortcutRow(
              icon: items[i].$1,
              title: items[i].$2,
              subtitle: items[i].$3,
              onTap: items[i].$4,
            ),
            if (i < items.length - 1)
              Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          ],
        ],
      ),
    );
  }
}

/// Satu baris pintasan fitur Mode Ramadan di dalam kartu daftar.
class _ShortcutRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShortcutRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        child: Row(
          children: [
            Container(
              width: 36.0,
              height: 36.0,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Icon(icon, size: 18.0, color: colors.accent),
            ),
            const SizedBox(width: QurafySpacing.space3),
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
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Icon(LucideIcons.chevronRight, size: 16.0, color: colors.faint),
          ],
        ),
      ),
    );
  }
}
