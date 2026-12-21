import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_consistency_heatmap.dart';
import '../../domain/hifz_schedule.dart';
import '../hifz_demo_data.dart';

/// Dashboard rencana hafalan aktif.
///
/// Satu permukaan gelap fokus di puncak (identitas rencana + progres + metrik),
/// lalu dua pekerjaan hari ini, jejak konsistensi hafalan, dan jadwal beberapa
/// hari ke depan sebagai daftar tenang tanpa kotak.
///
/// shortcut: data dummy dari [hifz_demo_data.dart] tanpa BLoC/repository.
class HifzHomePage extends StatelessWidget {
  const HifzHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final surah = quranSurahs[hifzDemoSurahNumber - 1];
    final schedule = hifzDemoSchedule;
    final today = hifzDemoToday;
    final memorized = today.startAyah - 1;
    final progress = memorized / hifzDemoTotalVerses;
    final visibleDays = schedule.days.take(7).toList(growable: false);
    final streak = hifzDemoCurrentDay - 1;

    final heatmapDays = List.generate(14, (i) {
      final dayNum = i + 1;
      return QfHeatmapDay(
        status: dayNum < hifzDemoCurrentDay
            ? QfHeatmapDayStatus.completed
            : QfHeatmapDayStatus.upcoming,
        isToday: dayNum == hifzDemoCurrentDay,
        dayNumber: dayNum,
      );
    });

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRouter.dashboardPath),
        ),
        actions: [
          IconButton(
            icon: Icon(
              LucideIcons.slidersHorizontal,
              color: colors.ink,
              size: 20.0,
            ),
            tooltip: context.l10n.hifzHomeChangePlan,
            onPressed: () => context.push(AppRouter.hifzGoalPath),
          ),
          const SizedBox(width: QurafySpacing.space2),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space2,
            QurafySpacing.space5,
            QurafySpacing.space8,
          ),
          children: [
            _PlanHero(
              surahName: surah.name,
              surahArabic: surah.arabicName,
              surahTranslation: surah.translation,
              totalVerses: hifzDemoTotalVerses,
              targetDays: hifzDemoTargetDays,
              ayatPerDay: schedule.ayatPerDay,
              currentDay: hifzDemoCurrentDay,
              memorized: memorized,
              progress: progress,
            ),

            const SizedBox(height: QurafySpacing.space6),

            QfSectionLabel(
              context.l10n.hifzToday,
              trailing: Text(
                context.l10n.hifzDayOfTotal(
                  hifzDemoCurrentDay,
                  hifzDemoTargetDays,
                ),
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            QfSurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _TodayTask(
                    icon: LucideIcons.headphones,
                    title: context.l10n.hifzNewMemorization,
                    subtitle: context.l10n.hifzVerseWithSurah(
                      today.startAyah,
                      hifzDemoSurahName,
                    ),
                    onTap: () => context.push(
                      AppRouter.hifzSessionPath(hifzDemoSurahName),
                    ),
                  ),
                  Container(
                    height: 1.0,
                    margin: const EdgeInsets.only(left: 66.0),
                    color: colors.edgeSoft,
                  ),
                  _TodayTask(
                    icon: LucideIcons.mic,
                    title: context.l10n.hifzMurajaah,
                    subtitle: context.l10n.hifzVerseRange(1, memorized),
                    onTap: () => context.push(
                      AppRouter.hifzMurajaahRoute(
                        getSurahStartPage(hifzDemoSurahNumber),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: QurafySpacing.space6),

            // Jejak konsistensi — memakai stamp card yang sama dengan Khatam,
            // supaya rasa "jejak harian" konsisten di seluruh aplikasi.
            QfConsistencyHeatmap(
              title: context.l10n.hifzTraceTitle,
              subtitle: context.l10n.hifzTraceSubtitle,
              days: heatmapDays,
              streakDays: streak,
            ),

            const SizedBox(height: QurafySpacing.space8),

            QfSectionLabel(
              context.l10n.hifzSchedule,
              trailing: Text(
                context.l10n.hifzDaysCount(hifzDemoTargetDays),
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            _ScheduleTimeline(
              days: visibleDays,
              currentDay: hifzDemoCurrentDay,
            ),
          ],
        ),
      ),
    );
  }
}

/// Permukaan gelap pembuka dashboard: identitas rencana, progres, dan metrik.
///
/// Memakai [QfPlanSurface] — satu-satunya massa gelap di layar, fokal point
/// tunggal seperti kartu target Khatam.
class _PlanHero extends StatelessWidget {
  final String surahName;
  final String surahArabic;
  final String surahTranslation;
  final int totalVerses;
  final int targetDays;
  final int ayatPerDay;
  final int currentDay;
  final int memorized;
  final double progress;

  const _PlanHero({
    required this.surahName,
    required this.surahArabic,
    required this.surahTranslation,
    required this.totalVerses,
    required this.targetDays,
    required this.ayatPerDay,
    required this.currentDay,
    required this.memorized,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfPlanSurface(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                ),
                child: Text(
                  context.l10n.hifzModeBadge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.0,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              Text(
                context.l10n.hifzDayOfTotal(currentDay, targetDays),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  surahName,
                  style: typography.fontVoice.copyWith(
                    color: Colors.white,
                    fontSize: 26.0,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 10.0),
              Text(
                surahArabic,
                textDirection: TextDirection.rtl,
                style: typography.arabic.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 20.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            context.l10n.hifzHeroMeta(
              surahTranslation,
              totalVerses,
              ayatPerDay,
            ),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  context.l10n.hifzMemorizedOfTotal(memorized, totalVerses),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 12.0,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                '${(progress * 100).round()}%',
                style: typography.heading.copyWith(
                  color: Colors.white,
                  fontSize: 18.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(100.0),
            child: Stack(
              children: [
                Container(
                  height: 6.0,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                FractionallySizedBox(
                  widthFactor: progress.clamp(0.0, 1.0),
                  child: Container(
                    height: 6.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.accent, colors.accentDeep],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16.0),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 12.0,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HeroMetric(
                    label: context.l10n.hifzMetricMemorized,
                    value: context.l10n.hifzVerseCount(memorized),
                  ),
                ),
                _HeroDivider(),
                Expanded(
                  child: _HeroMetric(
                    label: context.l10n.hifzMetricReview,
                    value: context.l10n.hifzVerseRange(1, memorized),
                  ),
                ),
                _HeroDivider(),
                Expanded(
                  child: _HeroMetric(
                    label: context.l10n.hifzMetricRemaining,
                    value: context.l10n.hifzVerseCount(totalVerses - memorized),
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

/// Satu metrik di dalam strip gelap: label kecil + nilai tebal.
class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeroMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.45),
            fontSize: 10.0,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.0,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Garis pemisah tipis antar-metrik di strip gelap.
class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.0,
      height: 24.0,
      margin: const EdgeInsets.symmetric(horizontal: 12.0),
      color: Colors.white.withValues(alpha: 0.12),
    );
  }
}

/// Satu pekerjaan hari ini: ikon · judul + keterangan · chevron.
class _TodayTask extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TodayTask({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: 14.0,
          ),
          child: Row(
            children: [
              Container(
                width: 38.0,
                height: 38.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                ),
                child: Icon(icon, size: 19.0, color: colors.muted),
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
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Icon(LucideIcons.chevronRight, size: 18.0, color: colors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Timeline jadwal: rel titik + garis, ayat Arab, dan metadata tiap hari.
class _ScheduleTimeline extends StatelessWidget {
  final List<HifzScheduleDay> days;
  final int currentDay;

  const _ScheduleTimeline({required this.days, required this.currentDay});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < days.length; i++)
          _TimelineItem(
            day: days[i],
            isDone: days[i].day < currentDay,
            isToday: days[i].day == currentDay,
            isLast: i == days.length - 1,
          ),
      ],
    );
  }
}

/// Satu hari dalam timeline: rel di kiri, isi di kanan.
class _TimelineItem extends StatelessWidget {
  final HifzScheduleDay day;
  final bool isDone;
  final bool isToday;
  final bool isLast;

  const _TimelineItem({
    required this.day,
    required this.isDone,
    required this.isToday,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22.0,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3.0),
                  child: _TimelineDot(isDone: isDone, isToday: isToday),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.0,
                      margin: const EdgeInsets.symmetric(vertical: 4.0),
                      color: isDone
                          ? colors.accent.withValues(alpha: 0.30)
                          : colors.edgeSoft,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: isLast ? 0.0 : QurafySpacing.space5,
              ),
              child: _TimelineContent(
                day: day,
                isDone: isDone,
                isToday: isToday,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Titik status pada rel timeline.
class _TimelineDot extends StatelessWidget {
  final bool isDone;
  final bool isToday;

  const _TimelineDot({required this.isDone, required this.isToday});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (isToday) {
      return Container(
        width: 13.0,
        height: 13.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.accent,
          boxShadow: [
            BoxShadow(
              color: colors.accent.withValues(alpha: 0.40),
              blurRadius: 6.0,
              spreadRadius: 1.5,
            ),
          ],
        ),
      );
    }

    if (isDone) {
      return Container(
        width: 11.0,
        height: 11.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.accent.withValues(alpha: 0.55),
        ),
      );
    }

    return Container(
      width: 11.0,
      height: 11.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.edge, width: 1.5),
      ),
    );
  }
}

/// Isi satu hari. Hari lain ringkas — hanya "Hari N · ayat" + status; hari ini
/// dibuka dengan ayat Arab sebagai satu-satunya titik fokus.
class _TimelineContent extends StatelessWidget {
  final HifzScheduleDay day;
  final bool isDone;
  final bool isToday;

  const _TimelineContent({
    required this.day,
    required this.isDone,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final range = day.startAyah == day.endAyah
        ? context.l10n.hifzVerseSingle(day.startAyah)
        : context.l10n.hifzVerseRange(day.startAyah, day.endAyah);

    if (isToday) return _buildToday(context, colors, typography, range);
    return _buildCompact(context, colors, typography, range);
  }

  Widget _buildToday(
    BuildContext context,
    QurafyColors colors,
    QurafyTypography typography,
    String range,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              context.l10n.hifzDayLabel(day.day),
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w700,
                fontSize: 14.0,
              ),
            ),
            const Spacer(),
            const _StatusLabel(isDone: false, isToday: true),
          ],
        ),
        const SizedBox(height: 10.0),
        QfSurfaceCard(
          radius: 14.0,
          padding: const EdgeInsets.fromLTRB(14.0, 14.0, 14.0, 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                hifzDemoVerse(day.startAyah),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: typography.arabic.copyWith(
                  color: colors.ink,
                  fontSize: 22.0,
                  height: 1.9,
                ),
              ),
              const SizedBox(height: 10.0),
              Row(
                children: [
                  Icon(LucideIcons.bookOpen, size: 12.0, color: colors.muted),
                  const SizedBox(width: 4.0),
                  Text(
                    range,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Text(
                    '·',
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Text(
                    context.l10n.hifzVerseCount(day.ayatCount),
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompact(
    BuildContext context,
    QurafyColors colors,
    QurafyTypography typography,
    String range,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 1.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.hifzDayWithRange(day.day, range),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(
                color: isDone ? colors.muted : colors.faint,
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          _StatusLabel(isDone: isDone, isToday: false),
        ],
      ),
    );
  }
}

/// Label status kecil dengan titik penanda.
class _StatusLabel extends StatelessWidget {
  final bool isDone;
  final bool isToday;

  const _StatusLabel({required this.isDone, required this.isToday});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (isToday) {
      return _row(
        typography,
        colors.accent,
        context.l10n.hifzStatusToday,
        colors.accent,
      );
    }
    if (isDone) {
      return _row(
        typography,
        colors.edge,
        context.l10n.hifzStatusDone,
        colors.muted,
      );
    }
    return _row(
      typography,
      colors.edge,
      context.l10n.hifzStatusUpcoming,
      colors.faint,
    );
  }

  Widget _row(
    QurafyTypography typography,
    Color dot,
    String label,
    Color textColor,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5.0,
          height: 5.0,
          decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
        ),
        const SizedBox(width: 5.0),
        Text(
          label,
          style: typography.caption.copyWith(
            color: textColor,
            fontSize: 11.0,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
