import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/ramadan_day_record.dart';
import '../../domain/entities/ramadan_progress_profile.dart';
import '../state/ramadan_ui_controller.dart';
import '../widgets/ramadan_check_in_tile.dart';
import '../widgets/ramadan_ornaments.dart';
import '../widgets/ramadan_status_view.dart';

/// Dasbor Hub Mode Ramadan 1448 H (`/ramadan/hub`).
///
/// Merangkum progres juz dan halaman, sisa hari, check-in ibadah harian
/// (tilawah, puasa, tarawih), kartu doa/ayat harian, serta akses cepat ke
/// kalender, koleksi lencana, pengaturan, dan pratinjau bagikan.
class RamadanHubPage extends StatelessWidget {
  final RamadanUiController? controller;

  const RamadanHubPage({super.key, this.controller});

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
          l10n.ramadanHubTitle,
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
          final localeCode = Localizations.localeOf(context).languageCode;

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
                  _HubProgressOverviewCard(profile: profile),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSectionLabel(l10n.ramadanQuickCheckInTitle),
                  const SizedBox(height: QurafySpacing.space2),
                  RamadanCheckInTile(
                    toggleKey: const ValueKey('ramadan_hub_checkin_tilawah'),
                    title: l10n.ramadanCheckTilawah,
                    subtitle: l10n.ramadanCheckTilawahDesc,
                    icon: LucideIcons.bookOpenCheck,
                    checked: today.tilawahDone,
                    onTap: () => resolvedController.toggleTodayCheckIn(
                      RamadanCheckInType.tilawah,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  RamadanCheckInTile(
                    toggleKey: const ValueKey('ramadan_hub_checkin_puasa'),
                    title: l10n.ramadanCheckPuasa,
                    subtitle: l10n.ramadanCheckPuasaDesc,
                    icon: LucideIcons.sunMedium,
                    checked: today.puasaDone,
                    onTap: () => resolvedController.toggleTodayCheckIn(
                      RamadanCheckInType.puasa,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  RamadanCheckInTile(
                    toggleKey: const ValueKey('ramadan_hub_checkin_tarawih'),
                    title: l10n.ramadanCheckTarawih,
                    subtitle: l10n.ramadanCheckTarawihDesc,
                    icon: LucideIcons.moonStar,
                    checked: today.tarawihDone,
                    onTap: () => resolvedController.toggleTodayCheckIn(
                      RamadanCheckInType.tarawih,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSectionLabel(l10n.ramadanDailyQuoteTitle),
                  const SizedBox(height: QurafySpacing.space2),
                  _DailyQuoteCard(
                    arabicText: profile.dailyQuote.arabicText,
                    translation: profile.dailyQuote.translationForLocale(
                      localeCode,
                    ),
                    reference: profile.dailyQuote.reference,
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSectionLabel(l10n.ramadanShortcutsTitle),
                  const SizedBox(height: QurafySpacing.space2),
                  _HubQuickLinksGrid(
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

/// Kartu ringkasan progres Hub Ramadan dengan 3 metrik kunci yang aman
/// membungkus pada layar 320dp + skala teks 1.3.
class _HubProgressOverviewCard extends StatelessWidget {
  final RamadanProgressProfile profile;

  const _HubProgressOverviewCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);

    return QfSurfaceCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.heroGradientStart, colors.heroGradientEnd],
      ),
      border: Border.all(color: ornament.goldBorder, width: 1.0),
      padding: QurafySpacing.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const RamadanCompactMotif(size: 36.0),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.ramadanDayBadge(profile.currentDay),
                      style: typography.caption.copyWith(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      l10n.ramadanJuzProgress(
                        profile.completedJuz,
                        profile.plan.targetJuz,
                      ),
                      style: typography.fontVoice.copyWith(
                        fontSize: 22.0,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const KetupatMark(size: 28.0),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          QfProgressBar(value: profile.progressRatio, height: 7.0),
          const SizedBox(height: QurafySpacing.space4),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: l10n.ramadanHubDaysLeftLabel,
                  value: l10n.ramadanHubDaysShort(profile.remainingDays),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: _MetricTile(
                  label: l10n.ramadanHubPagesLabel,
                  value: '${profile.completedPages}',
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: _MetricTile(
                  label: l10n.ramadanHubStreakLabel,
                  value: l10n.ramadanHubDaysShort(profile.streakDays),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kotak metrik kecil di dalam kartu ringkasan Hub Ramadan.
class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space2,
        vertical: QurafySpacing.space2,
      ),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: colors.edgeSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              fontSize: 11.0,
              color: colors.muted,
            ),
          ),
          const SizedBox(height: 2.0),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: colors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu doa & ayat pilihan harian dengan teks Arab yang nyaman dibaca.
class _DailyQuoteCard extends StatelessWidget {
  final String arabicText;
  final String translation;
  final String reference;

  const _DailyQuoteCard({
    required this.arabicText,
    required this.translation,
    required this.reference,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final ornament = RamadanOrnamentPalette.of(context);

    return QfSurfaceCard(
      padding: QurafySpacing.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            arabicText,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: QurafyTypography.getArabicTextStyle(
              fontFamilyKey: 'uthmanic',
              fontSize: 24.0,
              color: colors.ink,
            ).copyWith(height: 1.9),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            translation,
            style: typography.body.copyWith(
              fontSize: 14.0,
              color: colors.body,
              height: 1.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Row(
            children: [
              Icon(LucideIcons.sparkles, size: 14.0, color: ornament.gold),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  reference,
                  style: typography.caption.copyWith(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                    color: colors.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Grid akses cepat 2 kolom menuju Kalender, Koleksi, Pratinjau Bagikan, dan
/// Pengaturan Ramadan yang responsif pada lebar 320dp.
class _HubQuickLinksGrid extends StatelessWidget {
  final VoidCallback onCalendarTap;
  final VoidCallback onCollectionTap;
  final VoidCallback onShareTap;
  final VoidCallback onSettingsTap;

  const _HubQuickLinksGrid({
    required this.onCalendarTap,
    required this.onCollectionTap,
    required this.onShareTap,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _HubActionTile(
                icon: LucideIcons.calendarDays,
                label: l10n.ramadanShortcutCalendar,
                onTap: onCalendarTap,
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: _HubActionTile(
                icon: LucideIcons.award,
                label: l10n.ramadanShortcutCollection,
                onTap: onCollectionTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _HubActionTile(
                icon: LucideIcons.share2,
                label: l10n.ramadanShortcutShare,
                onTap: onShareTap,
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: _HubActionTile(
                icon: LucideIcons.settings2,
                label: l10n.ramadanShortcutSettings,
                onTap: onSettingsTap,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Satu ubin pintasan berbentuk kartu rapi pada Hub Ramadan.
class _HubActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HubActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      onTap: onTap,
      radius: 16.0,
      padding: QurafySpacing.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          const SizedBox(height: QurafySpacing.space3),
          Text(
            label,
            style: typography.body.copyWith(
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              color: colors.ink,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
