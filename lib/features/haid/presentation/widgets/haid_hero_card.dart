import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/haid_preview_store.dart';
import 'haid_date_formatter.dart';
import 'haid_palette.dart';

/// Kartu fokal utama halaman tracker haid bernuansa feminin lembut.
///
/// Membedakan dua fase secara visual dalam sekejap:
/// - Fase suci memakai permukaan terang bergradasi blush lembut dengan pita
///   siklus linear bernuansa rose-merah dan CTA rose-crimson elegan.
/// - Fase sedang haid beralih ke permukaan deep berry hangat yang tenang,
///   menampilkan hari aktif, status jeda ibadah, dan tombol penyelesaian
///   berkontras bersih.
class HaidHeroCard extends StatelessWidget {
  final HaidPreviewStore store;
  final VoidCallback onPrimaryAction;

  const HaidHeroCard({
    super.key,
    required this.store,
    required this.onPrimaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: store.isActive
          ? _ActiveCycleHero(
              key: const ValueKey('haid_hero_active'),
              store: store,
              onEnd: onPrimaryAction,
            )
          : _InactiveCycleHero(
              key: const ValueKey('haid_hero_inactive'),
              store: store,
              onStart: onPrimaryAction,
            ),
    );
  }
}

/// Tampilan fokal saat pengguna tidak sedang haid (fase suci) dengan nuansa
/// blush lembut dan CTA rose-crimson.
class _InactiveCycleHero extends StatelessWidget {
  final HaidPreviewStore store;
  final VoidCallback onStart;

  const _InactiveCycleHero({
    super.key,
    required this.store,
    required this.onStart,
  });

  String _headline(BuildContext context) {
    final l10n = context.l10n;
    final daysUntil = store.daysUntilNextStart;
    if (daysUntil == null) return l10n.haidStatusNoEstimate;
    if (daysUntil == 0) return l10n.haidDueToday;
    if (daysUntil < 0) return l10n.haidOverdueDays(daysUntil.abs());
    return l10n.haidDaysUntil(daysUntil);
  }

  String _subtitle(BuildContext context) {
    final l10n = context.l10n;
    final predicted = store.predictedNextStart;
    if (predicted == null) return l10n.haidStatusInactiveBody;
    return l10n.haidStatusInactivePredicted(
      HaidDateFormatter.dayMonth(context, predicted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final totalDays = store.averageCycleDays.clamp(14, 45);
    final currentDay = store.currentCycleDay.clamp(1, totalDays);

    return QfSurfaceCard(
      radius: 24.0,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [palette.heroBlushStart, palette.heroBlushEnd],
      ),
      border: Border.all(color: palette.heroBlushBorder, width: 1.0),
      padding: const EdgeInsets.all(QurafySpacing.space6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: QurafySpacing.space2,
            runSpacing: QurafySpacing.space2,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8.0,
                    height: 8.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.predictedTint,
                      border: Border.all(color: palette.periodRed, width: 1.5),
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  Flexible(
                    child: Text(
                      l10n.haidStatusInactive,
                      style: typography.label.copyWith(
                        color: palette.roseMuted,
                        fontSize: 13.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11.0,
                  vertical: 5.0,
                ),
                decoration: BoxDecoration(
                  color: palette.roseSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  border: Border.all(color: palette.roseBorder, width: 1.0),
                ),
                child: Text(
                  l10n.haidCycleDay(currentDay, totalDays),
                  style: typography.caption.copyWith(
                    color: palette.roseInk,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space5),
          Text(
            _headline(context),
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 30.0,
              fontWeight: FontWeight.w600,
              height: 1.15,
              letterSpacing: -0.7,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            _subtitle(context),
            style: typography.body.copyWith(
              color: palette.roseMuted,
              fontSize: 14.0,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          _CyclePhaseRibbon(
            totalDays: totalDays,
            currentDay: currentDay,
            periodDays: store.lastPeriodDays,
          ),
          const SizedBox(height: QurafySpacing.space6),
          _RoseHeroButton(
            label: l10n.haidActionStart,
            onActiveSurface: false,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}

/// Tampilan fokal saat pengguna sedang haid dengan permukaan deep berry
/// hangat, penanda jeda ibadah, dan tombol selesai berkontras lembut.
class _ActiveCycleHero extends StatelessWidget {
  final HaidPreviewStore store;
  final VoidCallback onEnd;

  const _ActiveCycleHero({super.key, required this.store, required this.onEnd});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final activeDay = store.activeDay < 1 ? 1 : store.activeDay;
    final typicalDays = store.averagePeriodDays.clamp(3, 14);
    final progress = (activeDay / typicalDays).clamp(0.12, 1.0);

    return Container(
      key: const ValueKey('haid_active_berry_surface'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.0),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.activeSurfaceStart, palette.activeSurfaceEnd],
        ),
        border: Border.all(color: palette.activeSurfaceBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: palette.activeSurfaceEnd.withValues(alpha: 0.24),
            blurRadius: 22.0,
            offset: const Offset(0.0, 8.0),
          ),
        ],
      ),
      padding: const EdgeInsets.all(QurafySpacing.space6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: QurafySpacing.space2,
            runSpacing: QurafySpacing.space2,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8.0,
                    height: 8.0,
                    decoration: BoxDecoration(
                      color: palette.activeOnSurface,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  Flexible(
                    child: Text(
                      l10n.haidStatusActive,
                      style: typography.label.copyWith(
                        color: palette.activeOnSurfaceMuted,
                        fontSize: 13.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11.0,
                  vertical: 5.0,
                ),
                decoration: BoxDecoration(
                  color: palette.activeChipBg,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  border: Border.all(
                    color: palette.activeChipBorder,
                    width: 1.0,
                  ),
                ),
                child: Text(
                  l10n.haidDialPausedTag,
                  style: typography.caption.copyWith(
                    color: palette.activeOnSurface,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space5),
          Text(
            l10n.haidCycleDayActive(activeDay),
            style: typography.heading.copyWith(
              color: palette.activeOnSurface,
              fontSize: 34.0,
              fontWeight: FontWeight.w600,
              height: 1.1,
              letterSpacing: -0.9,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            l10n.haidPromptBody,
            style: typography.body.copyWith(
              color: palette.activeOnSurfaceMuted,
              fontSize: 14.0,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),
          ClipRRect(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            child: SizedBox(
              height: 6.0,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: Colors.white.withValues(alpha: 0.18)),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.activeOnSurface,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusPill,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              l10n.haidActiveTypicalDuration(typicalDays),
              style: typography.caption.copyWith(
                color: palette.activeOnSurfaceMuted,
                fontSize: 12.0,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Wrap(
            spacing: QurafySpacing.space2,
            runSpacing: QurafySpacing.space2,
            children: [
              _PauseDetailTag(
                icon: LucideIcons.bellOff,
                label: l10n.haidPausePrayerTag,
              ),
              if (store.isPlanPaused)
                _PauseDetailTag(
                  icon: LucideIcons.bookOpen,
                  label: l10n.haidPauseKhatamTag,
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space6),
          _RoseHeroButton(
            label: l10n.haidActionEnd,
            onActiveSurface: true,
            onPressed: onEnd,
          ),
        ],
      ),
    );
  }
}

/// Penanda ringkas perlindungan jeda ibadah di dalam kartu fase aktif.
class _PauseDetailTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _PauseDetailTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final palette = HaidPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: palette.activeChipBg,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: palette.activeChipBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.0, color: palette.activeOnSurface),
          const SizedBox(width: 6.0),
          Flexible(
            child: Text(
              label,
              style: typography.caption.copyWith(
                color: palette.activeOnSurface,
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pita linear siklus horizontal bernuansa rose-merah yang memetakan hari haid
/// terakhir, hari bersih yang telah dilalui, serta titik posisi hari ini.
class _CyclePhaseRibbon extends StatelessWidget {
  final int totalDays;
  final int currentDay;
  final int periodDays;

  const _CyclePhaseRibbon({
    required this.totalDays,
    required this.currentDay,
    required this.periodDays,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.typography;
    final palette = HaidPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 18.0,
          child: CustomPaint(
            painter: _CycleRibbonPainter(
              totalDays: totalDays,
              currentDay: currentDay,
              periodDays: periodDays,
              trackColor: palette.roseTrack,
              elapsedColor: palette.predictedBorder.withValues(alpha: 0.35),
              periodColor: palette.periodRed,
              nodeColor: palette.ctaEnd,
              nodeRingColor: palette.heroBlushEnd,
            ),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                l10n.haidPhaseRibbonStart,
                style: typography.caption.copyWith(
                  color: palette.roseMuted,
                  fontSize: 12.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Flexible(
              child: Text(
                l10n.haidPhaseRibbonEnd(totalDays),
                textAlign: TextAlign.end,
                style: typography.caption.copyWith(
                  color: palette.roseMuted,
                  fontSize: 12.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Pelukis batang horizontal fase siklus dan simpul posisi hari ini.
class _CycleRibbonPainter extends CustomPainter {
  final int totalDays;
  final int currentDay;
  final int periodDays;
  final Color trackColor;
  final Color elapsedColor;
  final Color periodColor;
  final Color nodeColor;
  final Color nodeRingColor;

  const _CycleRibbonPainter({
    required this.totalDays,
    required this.currentDay,
    required this.periodDays,
    required this.trackColor,
    required this.elapsedColor,
    required this.periodColor,
    required this.nodeColor,
    required this.nodeRingColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const barHeight = 7.0;
    const nodeRadius = 6.5;
    final centerY = size.height / 2.0;
    final trackTop = centerY - (barHeight / 2.0);
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.0, trackTop, size.width, barHeight),
      const Radius.circular(barHeight / 2.0),
    );

    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    final safeTotal = totalDays < 1 ? 1 : totalDays;
    final elapsedFraction = (currentDay / safeTotal).clamp(0.0, 1.0);
    final elapsedWidth = size.width * elapsedFraction;
    if (elapsedWidth > 0.0) {
      final elapsedRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0.0, trackTop, elapsedWidth, barHeight),
        const Radius.circular(barHeight / 2.0),
      );
      canvas.drawRRect(elapsedRect, Paint()..color = elapsedColor);
    }

    if (periodDays > 0) {
      final periodFraction = (periodDays / safeTotal).clamp(0.0, 1.0);
      final periodWidth = size.width * periodFraction;
      final periodRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0.0, trackTop, periodWidth, barHeight),
        const Radius.circular(barHeight / 2.0),
      );
      canvas.drawRRect(periodRect, Paint()..color = periodColor);
    }

    final rawNodeX = safeTotal == 1
        ? size.width / 2.0
        : ((currentDay - 1) / (safeTotal - 1)).clamp(0.0, 1.0) * size.width;
    final clampedNodeX = rawNodeX.clamp(nodeRadius, size.width - nodeRadius);
    final nodeCenter = Offset(clampedNodeX, centerY);

    canvas.drawCircle(
      nodeCenter,
      nodeRadius + 2.0,
      Paint()..color = nodeRingColor,
    );
    canvas.drawCircle(nodeCenter, nodeRadius, Paint()..color = nodeColor);
  }

  @override
  bool shouldRepaint(covariant _CycleRibbonPainter oldDelegate) {
    return oldDelegate.totalDays != totalDays ||
        oldDelegate.currentDay != currentDay ||
        oldDelegate.periodDays != periodDays ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.elapsedColor != elapsedColor ||
        oldDelegate.periodColor != periodColor ||
        oldDelegate.nodeColor != nodeColor ||
        oldDelegate.nodeRingColor != nodeRingColor;
  }
}

/// Tombol aksi utama bernuansa rose-crimson (fase suci) atau blush-ivory
/// berkontras tinggi di atas permukaan deep berry (fase aktif).
class _RoseHeroButton extends StatelessWidget {
  final String label;
  final bool onActiveSurface;
  final VoidCallback onPressed;

  const _RoseHeroButton({
    required this.label,
    required this.onActiveSurface,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final radius = BorderRadius.circular(14.0);
    final foreground = onActiveSurface
        ? palette.activeButtonFg
        : palette.ctaForeground;

    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: onActiveSurface ? palette.activeButtonBg : null,
          gradient: onActiveSurface
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [palette.ctaStart, palette.ctaEnd],
                ),
          borderRadius: radius,
          boxShadow: onActiveSurface
              ? null
              : [
                  BoxShadow(
                    color: palette.ctaEnd.withValues(alpha: 0.22),
                    blurRadius: 14.0,
                    offset: const Offset(0.0, 5.0),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space5,
                  vertical: QurafySpacing.space3,
                ),
                child: Center(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: typography.label.copyWith(
                      color: foreground,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
