import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/haid_palette.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../utils/plan_formatters.dart';

const double _contentMaxWidth = 440.0;

/// Ringkasan rencana khatam aktif yang ditampilkan pada halaman Haid Pause.
///
/// Sengaja berdiri sendiri tanpa bergantung pada entitas BLoC atau model API
/// agar lapisan logika cukup memetakan rencana aktif ke data tampilan ini.
class HaidPausePlanInfo extends Equatable {
  /// Nama rencana khatam milik pengguna (mis. "Khatam Ramadhan").
  final String name;

  /// Jumlah hari target yang sudah diselesaikan.
  final int completedDays;

  /// Total hari target rencana khatam.
  final int totalDays;

  /// Persentase progres rencana (0 sampai 100).
  final double progressPercentage;

  /// Tanggal target selesai rencana saat ini.
  final DateTime targetDate;

  const HaidPausePlanInfo({
    required this.name,
    required this.completedDays,
    required this.totalDays,
    required this.progressPercentage,
    required this.targetDate,
  });

  @override
  List<Object?> get props => [
    name,
    completedDays,
    totalDays,
    progressPercentage,
    targetDate,
  ];
}

/// Data tampilan lengkap untuk halaman Haid Pause yang menggantikan isi
/// Khatam Planner selama haid aktif.
class HaidPauseViewData extends Equatable {
  /// Nomor hari haid yang sedang berjalan (dimulai dari 1).
  final int currentDay;

  /// Tanggal hari pertama haid berjalan.
  final DateTime startedOn;

  /// Perkiraan tanggal selesai haid (H), atau `null` bila belum tersedia.
  final DateTime? estimatedEndDate;

  /// Perkiraan lama haid dalam hari untuk menampilkan progres siklus.
  final int estimatedDurationDays;

  /// Menandakan haid sudah melewati tanggal perkiraan selesai (H).
  final bool isPastEstimate;

  /// Jumlah hari melewati perkiraan selesai. Bila `null` saat
  /// [isPastEstimate] bernilai `true`, nilai diturunkan dari selisih
  /// [currentDay] dan [estimatedDurationDays].
  final int? overdueDays;

  /// Informasi rencana khatam aktif yang dijeda, atau `null` bila pengguna
  /// belum memiliki rencana khatam aktif.
  final HaidPausePlanInfo? activePlan;

  /// Menandakan aksi penyelesaian haid sedang diproses.
  final bool isSubmitting;

  const HaidPauseViewData({
    required this.currentDay,
    required this.startedOn,
    this.estimatedEndDate,
    this.estimatedDurationDays = 6,
    this.isPastEstimate = false,
    this.overdueDays,
    this.activePlan,
    this.isSubmitting = false,
  });

  /// Nomor hari yang aman ditampilkan (minimal 1).
  int get safeCurrentDay => currentDay < 1 ? 1 : currentDay;

  /// Perkiraan durasi yang aman untuk perhitungan bar progres.
  int get safeEstimatedDuration => estimatedDurationDays.clamp(3, 14);

  /// Jumlah hari melewati perkiraan selesai H (minimal 1 saat melewati H).
  int get resolvedOverdueDays {
    if (!isPastEstimate) return 0;
    if (overdueDays != null && overdueDays! > 0) return overdueDays!;
    final diff = safeCurrentDay - safeEstimatedDuration;
    return diff > 0 ? diff : 1;
  }

  @override
  List<Object?> get props => [
    currentDay,
    startedOn,
    estimatedEndDate,
    estimatedDurationDays,
    isPastEstimate,
    overdueDays,
    activePlan,
    isSubmitting,
  ];
}

/// Halaman penuh "Haid Pause" yang menggantikan Khatam Planner selama haid
/// aktif berlangsung.
///
/// Mengikuti bahasa visual Qurafy: satu massa gelap fokal (`QfPlanSurface`)
/// untuk status haid aktif dan aksi utama "Selesai haid", diikuti kartu terang
/// `QfSurfaceCard` untuk ringkasan rencana khatam (atau keadaan tanpa rencana
/// aktif) serta baris akses ke Tracker haid.
class HaidPauseView extends StatelessWidget {
  /// State visual halaman Haid Pause.
  final HaidPauseViewData data;

  /// Dipanggil saat pengguna menekan tombol utama "Selesai haid".
  final VoidCallback onEndHaid;

  /// Dipanggil saat pengguna membuka halaman Tracker haid.
  final VoidCallback onOpenTracker;

  const HaidPauseView({
    super.key,
    required this.data,
    required this.onEndHaid,
    required this.onOpenTracker,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space4,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HaidPauseHeroCard(data: data, onEndHaid: onEndHaid),
              const SizedBox(height: QurafySpacing.space5),
              if (data.activePlan != null)
                _PausedPlanCard(plan: data.activePlan!)
              else
                const _NoActivePlanCard(),
              const SizedBox(height: QurafySpacing.space4),
              _TrackerAccessCard(onTap: onOpenTracker),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu fokal gelap tunggal yang menampilkan status hari haid, rentang mulai
/// hingga perkiraan selesai H, dan tombol utama penyelesaian haid.
class _HaidPauseHeroCard extends StatelessWidget {
  final HaidPauseViewData data;
  final VoidCallback onEndHaid;

  const _HaidPauseHeroCard({required this.data, required this.onEndHaid});

  String _statusBadgeLabel(BuildContext context) {
    final l10n = context.l10n;
    if (data.isPastEstimate) {
      return l10n.haidPauseBadgePastEstimate(data.resolvedOverdueDays);
    }
    return data.activePlan != null
        ? l10n.haidPauseBadgePlanPaused
        : l10n.haidPauseBadgeActive;
  }

  String _bodyCopy(BuildContext context) {
    final l10n = context.l10n;
    if (data.activePlan == null) return l10n.haidPauseBodyNoPlan;
    if (data.isPastEstimate) return l10n.haidPauseBodyPastEstimate;
    return l10n.haidPauseBodyNormal;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final activeDay = data.safeCurrentDay;
    final typicalDays = data.safeEstimatedDuration;
    final progress = (activeDay / typicalDays).clamp(0.12, 1.0);
    final estimatedEnd = data.estimatedEndDate;
    final estimatedEndValue = estimatedEnd != null
        ? formatLocalizedShortDate(context, estimatedEnd)
        : l10n.haidStatusNoEstimate;

    return QfPlanSurface(
      key: const ValueKey('haid_pause_hero_surface'),
      radius: 24.0,
      padding: const EdgeInsets.all(QurafySpacing.space5),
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
                      color: palette.activeAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  Flexible(
                    child: Text(
                      l10n.haidPauseTitle,
                      style: typography.label.copyWith(
                        color: Colors.white.withValues(alpha: 0.84),
                        fontSize: 13.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                key: const ValueKey('haid_pause_status_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11.0,
                  vertical: 5.0,
                ),
                decoration: BoxDecoration(
                  color: palette.activeBadgeBg,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  border: Border.all(
                    color: palette.activeBadgeBorder,
                    width: 1.0,
                  ),
                ),
                child: Text(
                  _statusBadgeLabel(context),
                  style: typography.caption.copyWith(
                    color: palette.activeBadgeFg,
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
            l10n.haidCycleDayActive(activeDay),
            style: typography.heading.copyWith(
              color: Colors.white,
              fontSize: 34.0,
              fontWeight: FontWeight.w600,
              height: 1.1,
              letterSpacing: -0.9,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            _bodyCopy(context),
            style: typography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 14.0,
              height: 1.5,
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
                  ColoredBox(color: palette.activeTrack),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.activeAccent,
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
          const SizedBox(height: QurafySpacing.space4),
          Container(
            padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _HeroDateColumn(
                      label: l10n.haidPauseStartedLabel,
                      value: formatLocalizedShortDate(context, data.startedOn),
                    ),
                  ),
                  VerticalDivider(
                    width: QurafySpacing.space4,
                    thickness: 1.0,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  Expanded(
                    child: _HeroDateColumn(
                      label: l10n.haidPauseEstimatedEndLabel,
                      value: estimatedEndValue,
                      highlightHint: data.isPastEstimate
                          ? l10n.haidPausePastEstimateHint
                          : null,
                      hintColor: palette.activeBadgeFg,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),
          _HeroEndHaidButton(
            label: l10n.haidActionEnd,
            isSubmitting: data.isSubmitting,
            onPressed: data.isSubmitting ? null : onEndHaid,
          ),
        ],
      ),
    );
  }
}

/// Kolom tanggal ringkas (label + nilai) di dalam kartu fokal gelap.
class _HeroDateColumn extends StatelessWidget {
  final String label;
  final String value;
  final String? highlightHint;
  final Color? hintColor;

  const _HeroDateColumn({
    required this.label,
    required this.value,
    this.highlightHint,
    this.hintColor,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: Colors.white.withValues(alpha: 0.68),
            fontSize: 12.0,
            height: 1.35,
          ),
        ),
        const SizedBox(height: QurafySpacing.space1),
        Text(
          value,
          style: typography.body.copyWith(
            color: Colors.white,
            fontSize: 14.0,
            fontWeight: FontWeight.w600,
            height: 1.3,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (highlightHint != null) ...[
          const SizedBox(height: 2.0),
          Text(
            highlightHint!,
            style: typography.caption.copyWith(
              color: hintColor ?? Colors.white.withValues(alpha: 0.78),
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}

/// Tombol utama putih berkontras tinggi di atas permukaan gelap `QfPlanSurface`.
class _HeroEndHaidButton extends StatelessWidget {
  final String label;
  final bool isSubmitting;
  final VoidCallback? onPressed;

  const _HeroEndHaidButton({
    required this.label,
    required this.isSubmitting,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final radius = BorderRadius.circular(14.0);
    final background = onPressed == null
        ? palette.activeButtonBg.withValues(alpha: 0.72)
        : palette.activeButtonBg;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: DecoratedBox(
        decoration: BoxDecoration(color: background, borderRadius: radius),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('haid_pause_end_button'),
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space5,
                  vertical: QurafySpacing.space3,
                ),
                child: Center(
                  child: isSubmitting
                      ? SizedBox(
                          width: 20.0,
                          height: 20.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              palette.activeButtonFg,
                            ),
                          ),
                        )
                      : Text(
                          label,
                          textAlign: TextAlign.center,
                          style: typography.label.copyWith(
                            color: palette.activeButtonFg,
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

/// Kartu terang yang menampilkan ringkasan rencana khatam aktif dalam status
/// terjeda: nama rencana, progres bacaan, target selesai, dan jaminan aman.
class _PausedPlanCard extends StatelessWidget {
  final HaidPausePlanInfo plan;

  const _PausedPlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final clampedProgress = (plan.progressPercentage / 100.0).clamp(0.0, 1.0);
    final roundedPct = plan.progressPercentage.round().clamp(0, 100);

    return QfSurfaceCard(
      key: const ValueKey('haid_pause_plan_card'),
      radius: 20.0,
      padding: const EdgeInsets.all(QurafySpacing.space5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: QurafySpacing.space3,
            runSpacing: QurafySpacing.space2,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.haidPausePlanSectionLabel,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    plan.name,
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontSize: 17.0,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 5.0,
                ),
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.pause, size: 11.0, color: colors.body),
                    const SizedBox(width: 5.0),
                    Flexible(
                      child: Text(
                        l10n.haidPausePlanStatusBadge,
                        style: typography.caption.copyWith(
                          color: colors.body,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.khatamProgressDayOfTotal(
                    plan.completedDays,
                    plan.totalDays,
                  ),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                '$roundedPct%',
                style: typography.caption.copyWith(
                  color: colors.ink,
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          ClipRRect(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            child: SizedBox(
              height: 6.0,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: colors.edgeSoft),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: clampedProgress,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.ink,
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
          const SizedBox(height: QurafySpacing.space4),
          Divider(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  l10n.haidPausePlanTargetLabel,
                  style: typography.body.copyWith(
                    color: colors.muted,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Text(
                formatLocalizedShortDate(context, plan.targetDate),
                textAlign: TextAlign.end,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Icon(
                  LucideIcons.shieldCheck,
                  size: 14.0,
                  color: colors.muted,
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: Text(
                  l10n.haidPausePlanSafeNote,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                    height: 1.45,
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

/// Keadaan tenang saat haid sedang aktif tetapi pengguna belum memiliki
/// rencana khatam aktif.
class _NoActivePlanCard extends StatelessWidget {
  const _NoActivePlanCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      key: const ValueKey('haid_pause_no_plan_card'),
      radius: 20.0,
      padding: const EdgeInsets.all(QurafySpacing.space5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40.0,
            height: 40.0,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.bookOpen, size: 18.0, color: colors.muted),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.haidPauseNoPlanTitle,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space1),
                Text(
                  l10n.haidPauseNoPlanBody,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 13.0,
                    height: 1.45,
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

/// Baris navigasi tenang untuk membuka Tracker haid secara langsung dari
/// halaman Haid Pause.
class _TrackerAccessCard extends StatelessWidget {
  final VoidCallback onTap;

  const _TrackerAccessCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);

    return Semantics(
      button: true,
      label: l10n.haidTitle,
      child: QfSurfaceCard(
        key: const ValueKey('haid_pause_open_tracker'),
        radius: 18.0,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space4,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44.0),
          child: Row(
            children: [
              Container(
                width: 38.0,
                height: 38.0,
                decoration: BoxDecoration(
                  color: palette.periodSoft,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Icon(
                  LucideIcons.droplet,
                  size: 16.0,
                  color: palette.periodAccent,
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.haidTitle,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      l10n.haidPauseTrackerSubtitle,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Icon(LucideIcons.chevronRight, size: 18.0, color: colors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
