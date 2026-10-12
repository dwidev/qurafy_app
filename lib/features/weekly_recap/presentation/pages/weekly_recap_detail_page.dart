import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../analytics/presentation/widgets/reading_bar_chart.dart';
import '../../domain/entities/weekly_recap.dart';
import '../../domain/entities/weekly_recap_helpers.dart';
import '../cubit/weekly_recap_cubit.dart';
import '../cubit/weekly_recap_state.dart';

class WeeklyRecapDetailPage extends StatelessWidget {
  final String? weekStart;

  const WeeklyRecapDetailPage({super.key, this.weekStart});

  @override
  Widget build(BuildContext context) {
    final effectiveWeekStart =
        weekStart ?? formatWeekStart(previousWeekStart(DateTime.now()));

    return BlocProvider(
      create: (context) =>
          getIt<WeeklyRecapCubit>()..load(weekStart: effectiveWeekStart),
      child: _WeeklyRecapDetailView(weekStart: effectiveWeekStart),
    );
  }
}

class _WeeklyRecapDetailView extends StatelessWidget {
  final String weekStart;

  const _WeeklyRecapDetailView({required this.weekStart});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Rekap Mingguan',
          style: context.typography.heading.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<WeeklyRecapCubit, WeeklyRecapState>(
          builder: (context, state) {
            if (state is WeeklyRecapLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is WeeklyRecapError) {
              final isProRequired = state.code == weeklyRecapProRequiredCode;
              if (isProRequired) {
                return _ProRequiredView(
                  onRetry: () {
                    context.read<WeeklyRecapCubit>().load(weekStart: weekStart);
                  },
                );
              }
              return _ErrorView(
                message: state.message,
                onRetry: () =>
                    context.read<WeeklyRecapCubit>().load(weekStart: weekStart),
              );
            }

            final WeeklyRecap? recap = switch (state) {
              WeeklyRecapLoaded(:final recap) => recap,
              WeeklyRecapEmpty(:final recap) => recap,
              _ => null,
            };

            if (recap != null) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  QurafySpacing.space4,
                  QurafySpacing.space2,
                  QurafySpacing.space4,
                  QurafySpacing.space8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (recap.isEmpty)
                      _EmptyWeekView()
                    else ...[
                      _WeekSummary(recap: recap),
                      const SizedBox(height: QurafySpacing.space6),
                      _WeeklyBarChart(days: recap.dailyBreakdown),
                      const SizedBox(height: QurafySpacing.space6),
                      _DailyBreakdownList(days: recap.dailyBreakdown),
                    ],
                  ],
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _ProRequiredView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ProRequiredView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.all(QurafySpacing.space6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
            child: Icon(LucideIcons.lock, color: colors.accent, size: 28),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            'Fitur Pro',
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 20.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Rekap mingguan adalah fitur Qurafy Pro. Upgrade untuk melihat riwayat bacaan harian dan statistik pekan.',
            style: typography.body.copyWith(color: colors.muted, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space4),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: () => context.push(AppRouter.subscriptionPlansPath),
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.onAccent,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Lihat Paket Pro',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            'Teks mushaf, terjemahan, dan audio qari tetap gratis',
            style: typography.caption.copyWith(color: colors.faint),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.all(QurafySpacing.space6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
            child: Icon(LucideIcons.alertCircle, color: colors.faint, size: 28),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            'Gagal memuat',
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 20.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            message,
            style: typography.body.copyWith(color: colors.muted, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space4),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(LucideIcons.refreshCw, size: 16.0),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _EmptyWeekView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space6,
        vertical: QurafySpacing.space8,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.edgeSoft.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
            child: Icon(LucideIcons.bookOpen, color: colors.faint, size: 28),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            'Belum ada bacaan pekan ini',
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 15.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Rekap mingguan akan terisi otomatis setelah kamu menyelesaikan jadwal baca.',
            style: typography.caption.copyWith(
              color: colors.muted,
              height: 1.5,
              fontSize: 12.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _WeekSummary extends StatelessWidget {
  final WeeklyRecap recap;

  const _WeekSummary({required this.recap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '${recap.totalDurationMinutes}',
              style: typography.heading.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
                fontSize: 28.0,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'menit baca pekan ini',
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ),
        if (recap.planName != null) ...[
          const SizedBox(height: QurafySpacing.space2),
          Text(
            recap.planName!,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ],
        if (recap.weekSurahRangeLabel.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  recap.weekSurahRangeLabel,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 15.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (recap.weekSurahRangeLabelAr.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  recap.weekSurahRangeLabelAr,
                  textDirection: TextDirection.rtl,
                  style: typography.arabic.copyWith(
                    color: colors.faint,
                    fontSize: 25.0,
                    height: 1.2,
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: QurafySpacing.space4),
        Divider(
          height: 1,
          thickness: 1,
          color: colors.edgeSoft.withValues(alpha: 0.7),
        ),
        const SizedBox(height: 10),
        Text(
          '${recap.totalPagesRead} halaman \u00b7 ${recap.activeDays} hari aktif \u00b7 ${recap.targetMetDays} target tercapai',
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}

/// Grafik batang vertikal menit baca tujuh hari, memakai [ReadingBarChart]
/// yang sama dengan halaman Analitik — jadi bahasanya konsisten: batang naik
/// ke atas, angka menit di puncaknya, nama hari di bawah.
///
/// Rekap §8.3 tidak mengirim target menit harian, jadi [ReadingBarChart] dipakai
/// **tanpa** `targetMinutes` — tidak ada garis target yang dikarang. `isToday`
/// juga tak pernah diisi: pekan rekap sudah lewat seluruhnya, tidak ada hari
/// yang berstatus "hari ini" di dalamnya.
class _WeeklyBarChart extends StatelessWidget {
  final List<WeeklyDayBreakdown> days;

  const _WeeklyBarChart({required this.days});

  @override
  Widget build(BuildContext context) {
    final points = [
      for (final day in days)
        DailyReadingPoint(
          dayLabel: day.dayName,
          minutesRead: day.durationMinutes,
          isTargetMet: day.isTargetMet,
        ),
    ];

    return ReadingBarChart(points: points, showHeader: false);
  }
}

class _DailyBreakdownList extends StatelessWidget {
  final List<WeeklyDayBreakdown> days;

  const _DailyBreakdownList({required this.days});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              QurafySpacing.space4,
              QurafySpacing.space4,
              QurafySpacing.space2,
            ),
            child: Text(
              'Rincian harian',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.5,
              ),
            ),
          ),
          for (int i = 0; i < days.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                ),
                child: Container(height: 1, color: colors.edgeSoft),
              ),
            _DailyRow(day: days[i]),
          ],
          const SizedBox(height: QurafySpacing.space1),
        ],
      ),
    );
  }
}

class _DailyRow extends StatelessWidget {
  final WeeklyDayBreakdown day;

  const _DailyRow({required this.day});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final String statusLabel = switch (day.status) {
      WeeklyDayStatus.completed => 'Selesai',
      WeeklyDayStatus.paused => 'Dijeda',
      WeeklyDayStatus.missed => 'Terlewat',
      WeeklyDayStatus.today => 'Hari ini',
      WeeklyDayStatus.upcoming => 'Mendatang',
    };

    final (Color chipBg, Color chipFg) = switch (day.status) {
      WeeklyDayStatus.completed => (colors.accentSoft, colors.accent),
      WeeklyDayStatus.paused => (colors.edgeSoft, colors.muted),
      WeeklyDayStatus.missed => (colors.edgeSoft, colors.muted),
      WeeklyDayStatus.today => (colors.accentSoft, colors.accent),
      WeeklyDayStatus.upcoming => (
        colors.edgeSoft.withValues(alpha: 0.5),
        colors.faint,
      ),
    };

    final surahRange = day.formattedVerseRange;
    final surahRangeAr = day.formattedArabicRange;
    final showBelowTarget =
        day.status == WeeklyDayStatus.completed && !day.isTargetMet;
    final dayProgress = day.dayProgressLabel;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${day.dayName} \u00b7 ${day.date.split('-').last}',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                    fontSize: 13.0,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7.0,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                ),
                child: Text(
                  statusLabel,
                  style: typography.caption.copyWith(
                    color: chipFg,
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${day.durationMinutes} menit \u00b7 ${day.pagesRead} halaman'
            '${showBelowTarget ? ' \u00b7 di bawah target' : ''}',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.0,
            ),
          ),
          // Progres hari plan ("Hari 1 dari 30", §8.3) — hanya muncul saat
          // hari itu punya jadwal khatam; hari tanpa jadwal melewatkannya.
          if (dayProgress.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              dayProgress,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 10.5,
              ),
            ),
          ],
          if (surahRange.isNotEmpty) ...[
            const SizedBox(height: 3),
            Row(
              children: [
                Expanded(
                  child: Text(
                    surahRange,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.0,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (surahRangeAr.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    surahRangeAr,
                    textDirection: TextDirection.rtl,
                    style: typography.arabic.copyWith(
                      color: colors.faint,
                      fontSize: 23.0,
                      height: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (day.shouldShowSessions) ...[
            const SizedBox(height: 6),
            _SessionSection(sessions: day.sessions),
          ],
          if (day.hasReflection) ...[
            const SizedBox(height: 8),
            _ReflectionRow(reflection: day.reflection!),
          ],
        ],
      ),
    );
  }
}

class _SessionSection extends StatefulWidget {
  final List<WeeklyDaySession> sessions;

  const _SessionSection({required this.sessions});

  @override
  State<_SessionSection> createState() => _SessionSectionState();
}

class _SessionSectionState extends State<_SessionSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final sessions = widget.sessions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              Text(
                '${sessions.length} sesi baca',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                _expanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                color: colors.faint,
                size: 14.0,
              ),
            ],
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 8),
          for (int i = 0; i < sessions.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _SessionRow(session: sessions[i], index: i + 1),
          ],
        ],
      ],
    );
  }
}

class _SessionRow extends StatelessWidget {
  final WeeklyDaySession session;
  final int index;

  const _SessionRow({required this.session, required this.index});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final pos = session.positionLabel;
    final tr = session.timeRange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$index',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontWeight: FontWeight.w700,
                fontSize: 10.0,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (pos.isNotEmpty)
                  Text(
                    pos,
                    style: typography.caption.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.0,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                else if (tr.isNotEmpty)
                  Text(
                    tr,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.0,
                    ),
                  ),
                if (pos.isNotEmpty && tr.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    tr,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${session.durationMinutes} mnt',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.w600,
              fontSize: 10.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReflectionRow extends StatelessWidget {
  final WeeklyDayReflection reflection;

  const _ReflectionRow({required this.reflection});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final note = reflection.note?.trim();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(reflection.feelingEmoji, style: const TextStyle(fontSize: 13.0)),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                reflection.feelingLabel,
                style: typography.label.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 11.0,
                ),
              ),
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  note,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
