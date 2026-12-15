import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/haid_preview_store.dart';

const List<String> _monthShortId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _monthShortEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Memformat tanggal ringkas sesuai bahasa aktif (`15 Des` / `15 Dec`).
String _formatDayMonth(BuildContext context, DateTime date) {
  final isIndonesian = Localizations.localeOf(context).languageCode == 'id';
  final months = isIndonesian ? _monthShortId : _monthShortEn;
  return '${date.day} ${months[date.month - 1]}';
}

/// Halaman tracker haid dengan fokus pada posisi hari di dalam siklus.
///
/// Seluruh data sementara bersumber dari [HaidPreviewStore]. Hierarki halaman
/// dibentuk oleh skala dan ruang: dial siklus 28-hari menjadi satu-satunya
/// pusat perhatian di atas, diikuti metrik ringkas, catatan siklus proporsional,
/// dan preferensi yang ditarik ke bottom sheet agar layar tidak terbaca seperti
/// halaman pengaturan biasa.
class HaidTrackerPage extends StatelessWidget {
  const HaidTrackerPage({super.key});

  static const String path = '/settings/haid';

  void _openPreferencesSheet(BuildContext context) {
    final colors = context.colors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (_) => const _HaidPreferencesSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final store = HaidPreviewStore.instance;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.pop(),
        ),
        title: Text(
          l10n.haidTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
        actions: [
          IconButton(
            tooltip: l10n.haidPreferencesTitle,
            icon: Icon(
              LucideIcons.slidersHorizontal,
              color: colors.body,
              size: 19.0,
            ),
            onPressed: () => _openPreferencesSheet(context),
          ),
          const SizedBox(width: QurafySpacing.space1),
        ],
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space5,
              QurafySpacing.space3,
              QurafySpacing.space5,
              QurafySpacing.space8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CycleHero(store: store),
                const SizedBox(height: QurafySpacing.space6),
                _HaidActionButton(
                  label: store.isActive
                      ? l10n.haidActionEnd
                      : l10n.haidActionStart,
                  // Aksi utama monokrom: tinta penuh untuk memulai, garis
                  // tipis untuk menutup. Hijau hanya dipakai di tempat lain
                  // yang memang butuh penekanan.
                  filled: !store.isActive,
                  onPressed: store.isActive ? store.endToday : store.startToday,
                ),
                const SizedBox(height: QurafySpacing.space6),
                _CycleMetricsStrip(store: store),
                const SizedBox(height: QurafySpacing.space8),
                _CycleChronicle(store: store),
                const SizedBox(height: QurafySpacing.space8),
                _PreferencesEntryRow(
                  store: store,
                  onTap: () => _openPreferencesSheet(context),
                ),
                const SizedBox(height: QurafySpacing.space4),
                Text(
                  l10n.haidPrivacyNote,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Bagian fokal halaman: dial siklus radial, status utama, dan satu kalimat
/// konteks di bawahnya.
/// Tombol aksi utama halaman ini. Sengaja bukan `QfButton`: varian primary
/// berwarna aksen, sedangkan halaman haid monokrom supaya tenang dan tidak
/// terbaca seperti ajakan berbelanja.
class _HaidActionButton extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onPressed;

  const _HaidActionButton({
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final radius = BorderRadius.circular(QurafySpacing.radiusXl);

    return Semantics(
      button: true,
      child: Material(
        color: filled ? colors.ink : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: filled ? BorderSide.none : BorderSide(color: colors.edge),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Text(
                label,
                style: typography.label.copyWith(
                  color: filled ? colors.paper : colors.ink,
                  fontSize: 15.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CycleHero extends StatelessWidget {
  final HaidPreviewStore store;

  const _CycleHero({required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final predicted = store.predictedNextStart;

    final subtitle = store.isActive
        ? l10n.haidStatusActiveBody(store.activeDay)
        : predicted == null
        ? l10n.haidStatusInactiveBody
        : l10n.haidStatusInactivePredicted(_formatDayMonth(context, predicted));

    return Column(
      children: [
        _CycleDial(store: store),
        const SizedBox(height: QurafySpacing.space5),
        Text(
          store.isActive ? l10n.haidStatusActive : l10n.haidStatusInactive,
          textAlign: TextAlign.center,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontSize: 22.0,
            fontWeight: FontWeight.w600,
            height: 1.2,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300.0),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

/// Dial presisi yang memetakan setiap hari dalam siklus secara melingkar dari
/// posisi jam 12 searah jarum jam, menandai fase haid serta posisi hari ini.
class _CycleDial extends StatelessWidget {
  final HaidPreviewStore store;

  const _CycleDial({required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final totalDays = store.averageCycleDays.clamp(14, 45);
    final currentDay = store.currentCycleDay;

    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = math
            .min(constraints.maxWidth - QurafySpacing.space6, 232.0)
            .clamp(184.0, 232.0);
        final innerExtent = diameter * 0.58;

        return Center(
          child: SizedBox(
            width: diameter,
            height: diameter,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: store.isActive ? 1.0 : 0.0),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              builder: (context, activeBlend, child) {
                return CustomPaint(
                  painter: _CycleDialPainter(
                    totalDays: totalDays,
                    currentDay: currentDay,
                    isActive: store.isActive,
                    activeBlend: activeBlend,
                    lastPeriodDays: store.lastPeriodDays,
                    averagePeriodDays: store.averagePeriodDays,
                    inkColor: colors.ink,
                    bodyColor: colors.body,
                    mutedColor: colors.muted,
                    edgeColor: colors.edge,
                    edgeSoftColor: colors.edgeSoft,
                    accentColor: colors.ink,
                    accentFaintColor: colors.edgeSoft,
                  ),
                  child: child,
                );
              },
              child: Center(
                child: SizedBox(
                  width: innerExtent,
                  height: innerExtent,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.haidDialDayPrefix,
                          style: typography.label.copyWith(
                            color: store.isActive ? colors.ink : colors.muted,
                            fontSize: 12.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space1),
                        Text(
                          '$currentDay',
                          style: typography.heading.copyWith(
                            color: colors.ink,
                            fontSize: 52.0,
                            fontWeight: FontWeight.w600,
                            height: 1.0,
                            letterSpacing: -1.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space1),
                        Text(
                          store.isActive
                              ? l10n.haidDialPausedTag
                              : l10n.haidDialOfTotal(store.averageCycleDays),
                          style: typography.caption.copyWith(
                            color: store.isActive ? colors.ink : colors.muted,
                            fontSize: 13.0,
                            fontWeight: store.isActive
                                ? FontWeight.w500
                                : FontWeight.w400,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Pelukis goresan hari melingkar untuk [_CycleDial].
class _CycleDialPainter extends CustomPainter {
  final int totalDays;
  final int currentDay;
  final bool isActive;
  final double activeBlend;
  final int lastPeriodDays;
  final int averagePeriodDays;
  final Color inkColor;
  final Color bodyColor;
  final Color mutedColor;
  final Color edgeColor;
  final Color edgeSoftColor;
  final Color accentColor;
  final Color accentFaintColor;

  const _CycleDialPainter({
    required this.totalDays,
    required this.currentDay,
    required this.isActive,
    required this.activeBlend,
    required this.lastPeriodDays,
    required this.averagePeriodDays,
    required this.inkColor,
    required this.bodyColor,
    required this.mutedColor,
    required this.edgeColor,
    required this.edgeSoftColor,
    required this.accentColor,
    required this.accentFaintColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final outerRadius = (math.min(size.width, size.height) / 2.0) - 14.0;
    final innerRingRadius = outerRadius - 22.0;

    if (activeBlend > 0.0) {
      final fillPaint = Paint()
        ..color = accentFaintColor.withValues(
          alpha: accentFaintColor.a * activeBlend,
        )
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, innerRingRadius, fillPaint);
    }

    final guidePaint = Paint()
      ..color = edgeSoftColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, innerRingRadius, guidePaint);

    final activeIndex = (currentDay - 1).clamp(0, totalDays - 1);
    final step = (2.0 * math.pi) / totalDays;

    for (var i = 0; i < totalDays; i++) {
      final angle = (-math.pi / 2.0) + (i * step);
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);
      final isToday = i == activeIndex;

      if (isToday) {
        final nodeRadius = outerRadius - 4.5;
        final nodeCenter = Offset(
          center.dx + nodeRadius * cosA,
          center.dy + nodeRadius * sinA,
        );
        final nodeColor = isActive ? accentColor : inkColor;
        final haloPaint = Paint()
          ..color = nodeColor.withValues(alpha: 0.16)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(nodeCenter, 8.5, haloPaint);

        final dotPaint = Paint()
          ..color = nodeColor
          ..style = PaintingStyle.fill;
        canvas.drawCircle(nodeCenter, 4.2, dotPaint);
        continue;
      }

      Color tickColor;
      double strokeWidth;
      double outerOffset = 0.0;
      double innerOffset = 9.0;

      if (isActive) {
        if (i < activeIndex) {
          tickColor = accentColor;
          strokeWidth = 2.8;
          outerOffset = 1.0;
          innerOffset = 12.0;
        } else if (i < averagePeriodDays) {
          tickColor = accentColor.withValues(alpha: 0.30);
          strokeWidth = 2.2;
          innerOffset = 10.5;
        } else {
          tickColor = edgeColor;
          strokeWidth = 1.8;
          innerOffset = 8.5;
        }
      } else {
        if (i < lastPeriodDays) {
          tickColor = bodyColor;
          strokeWidth = 2.6;
          outerOffset = 0.5;
          innerOffset = 12.0;
        } else if (i < activeIndex) {
          tickColor = mutedColor;
          strokeWidth = 2.0;
          innerOffset = 9.5;
        } else {
          tickColor = edgeColor;
          strokeWidth = 1.8;
          innerOffset = 8.5;
        }
      }

      final startPoint = Offset(
        center.dx + (outerRadius - innerOffset) * cosA,
        center.dy + (outerRadius - innerOffset) * sinA,
      );
      final endPoint = Offset(
        center.dx + (outerRadius + outerOffset) * cosA,
        center.dy + (outerRadius + outerOffset) * sinA,
      );

      final tickPaint = Paint()
        ..color = tickColor
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(startPoint, endPoint, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CycleDialPainter oldDelegate) {
    return oldDelegate.totalDays != totalDays ||
        oldDelegate.currentDay != currentDay ||
        oldDelegate.isActive != isActive ||
        oldDelegate.activeBlend != activeBlend ||
        oldDelegate.lastPeriodDays != lastPeriodDays ||
        oldDelegate.averagePeriodDays != averagePeriodDays ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.inkColor != inkColor;
  }
}

/// Dua metrik ringkas di bawah CTA utama, dipisahkan garis rambut tipis tanpa
/// kartu tambahan.
class _CycleMetricsStrip extends StatelessWidget {
  final HaidPreviewStore store;

  const _CycleMetricsStrip({required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final rightLabel = store.isActive
        ? l10n.haidMetricStartedOn
        : l10n.haidMetricAveragePeriod;
    final rightValue = store.isActive
        ? _formatDayMonth(context, store.activeStart!)
        : store.history.isEmpty
        ? l10n.haidMetricUnavailable
        : l10n.haidDaysCount(store.averagePeriodDays);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space4),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.edgeSoft),
          bottom: BorderSide(color: colors.edgeSoft),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MetricCell(
                label: l10n.haidAverageCycle,
                value: l10n.haidDaysCount(store.averageCycleDays),
              ),
            ),
            VerticalDivider(
              width: QurafySpacing.space6,
              thickness: 1.0,
              color: colors.edgeSoft,
            ),
            Expanded(
              child: _MetricCell(label: rightLabel, value: rightValue),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  final String label;
  final String value;

  const _MetricCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.0,
          ),
        ),
        const SizedBox(height: QurafySpacing.space1),
        Text(
          value,
          style: typography.body.copyWith(
            color: colors.ink,
            fontSize: 16.0,
            fontWeight: FontWeight.w600,
            height: 1.25,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Catatan siklus terdahulu dengan batang durasi proporsional, ditempatkan
/// secara sekunder di bawah fokal utama.
class _CycleChronicle extends StatelessWidget {
  final HaidPreviewStore store;

  const _CycleChronicle({required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final entries = store.history.reversed.toList();
    final scaleDays = store.historyScaleDays;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.haidChronicleHeading,
                style: typography.label.copyWith(
                  color: colors.body,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (entries.isNotEmpty)
              Text(
                l10n.haidChronicleCount(entries.length),
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        if (entries.isEmpty)
          Text(
            l10n.haidChronicleEmpty,
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
            ),
          )
        else
          for (var i = 0; i < entries.length; i++)
            _ChronicleRow(
              cycle: entries[i],
              scaleDays: scaleDays,
              showTopDivider: i > 0,
            ),
      ],
    );
  }
}

class _ChronicleRow extends StatelessWidget {
  final HaidCycle cycle;
  final int scaleDays;
  final bool showTopDivider;

  const _ChronicleRow({
    required this.cycle,
    required this.scaleDays,
    required this.showTopDivider,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final barFraction = (cycle.days / scaleDays).clamp(0.10, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
      decoration: showTopDivider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: colors.edgeSoft)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.haidHistoryRange(
                    _formatDayMonth(context, cycle.start),
                    _formatDayMonth(context, cycle.end),
                  ),
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Text(
                l10n.haidDaysCount(cycle.days),
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 13.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          FractionallySizedBox(
            widthFactor: barFraction,
            alignment: Alignment.centerLeft,
            child: Container(
              height: 4.0,
              decoration: BoxDecoration(
                color: colors.muted.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pintu masuk sekunder menuju sheet preferensi notifikasi & pemberitahuan
/// bacaan, menggantikan deretan sakelar langsung di badan halaman.
class _PreferencesEntryRow extends StatelessWidget {
  final HaidPreviewStore store;
  final VoidCallback onTap;

  const _PreferencesEntryRow({required this.store, required this.onTap});

  String _summaryText(BuildContext context) {
    final l10n = context.l10n;
    if (store.remindersEnabled && store.quranNoticeEnabled) {
      return l10n.haidPreferencesAllOn;
    }
    if (store.remindersEnabled) return l10n.haidPreferencesReminderOnly;
    if (store.quranNoticeEnabled) return l10n.haidPreferencesQuranOnly;
    return l10n.haidPreferencesAllOff;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.edgeSoft),
          bottom: BorderSide(color: colors.edgeSoft),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.haidPreferencesTitle,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        _summaryText(context),
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Text(
                  l10n.haidPreferencesAction,
                  style: typography.label.copyWith(
                    color: colors.muted,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sheet preferensi siklus: menampung dua sakelar pengingat dan catatan
/// privasi agar halaman utama tetap bersih dan tenang.
class _HaidPreferencesSheet extends StatelessWidget {
  const _HaidPreferencesSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final store = HaidPreviewStore.instance;

    return SafeArea(
      top: false,
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space5,
              QurafySpacing.space3,
              QurafySpacing.space5,
              QurafySpacing.space6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: colors.edge,
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusPill,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space5),
                Text(
                  l10n.haidPreferencesTitle,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                _PreferenceSwitchRow(
                  title: l10n.haidReminderTitle,
                  subtitle: l10n.haidReminderSubtitle,
                  value: store.remindersEnabled,
                  onChanged: store.setRemindersEnabled,
                ),
                Divider(height: 1.0, color: colors.edgeSoft),
                _PreferenceSwitchRow(
                  title: l10n.haidQuranNoticeTitle,
                  subtitle: l10n.haidQuranNoticeSubtitle,
                  value: store.quranNoticeEnabled,
                  onChanged: store.setQuranNoticeEnabled,
                ),
                const SizedBox(height: QurafySpacing.space4),
                Text(
                  l10n.haidPrivacyNote,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PreferenceSwitchRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PreferenceSwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
