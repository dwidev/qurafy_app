import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/plan_pause.dart';
import '../../domain/utils/plan_pause_calculator.dart';

const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agt',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Halaman penuh saat rencana dijeda.
///
/// Menggantikan isi Plan Detail, bukan menumpukinya: selama jeda tidak ada
/// target harian yang perlu dikejar, jadi yang ditampilkan adalah keadaan
/// perjalanan — sampai kapan, apa yang dibekukan, dan apa yang tidak hilang.
/// Membaca tetap boleh, karena itu jalan ke bacaan hari ini tetap disediakan.
class PauseOverlayView extends StatelessWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;
  final KhatamSchedule? todaySchedule;

  /// Alasan menjeda. Server belum menyimpannya, jadi boleh kosong — termasuk
  /// saat pengguna tidak mengisi apa pun.
  final String? pauseReason;

  final VoidCallback onResume;
  final VoidCallback onExtend;
  final VoidCallback? onReadToday;

  const PauseOverlayView({
    super.key,
    required this.plan,
    required this.onResume,
    required this.onExtend,
    this.overview,
    this.todaySchedule,
    this.pauseReason,
    this.onReadToday,
  });

  PlanPause? get _runningPause =>
      plan.pauses.isNotEmpty ? plan.pauses.last : null;

  DateTime? get _pausedUntil => plan.pausedUntil ?? _runningPause?.endDate;

  int get _pauseLength {
    final start = _runningPause?.startDate;
    final end = _pausedUntil;
    if (start == null || end == null) return 0;

    return PlanPauseCalculator.pauseLengthInDays(
      startDate: start,
      endDate: end,
    );
  }

  /// Target setelah jeda berakhir. Selama jeda, `plan.targetDate` masih tanggal
  /// lama — server baru menggesernya saat resume.
  DateTime get _projectedTargetDate => PlanPauseCalculator.projectedTargetDate(
    targetDate: plan.targetDate,
    totalShiftDays: plan.totalPauseShiftDays,
  );

  String _formatDate(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

  String _shortRange(PlanPause pause) {
    final start = pause.startDate;
    final end = pause.endDate;
    final sameMonth = start.month == end.month && start.year == end.year;

    final startLabel = sameMonth
        ? '${start.day}'
        : '${start.day} ${_monthNames[start.month - 1]}';
    final endLabel = '${end.day} ${_monthNames[end.month - 1]}';
    return '$startLabel – $endLabel · ${pause.effectiveShiftDays} hari';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isOverdue = plan.isPauseOverdue;
    final pausedUntil = _pausedUntil;
    final isTodayCompleted = todaySchedule?.isCompleted ?? false;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space6,
        QurafySpacing.space8,
        QurafySpacing.space6,
        QurafySpacing.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isOverdue ? LucideIcons.circlePlay : LucideIcons.circlePause,
              color: colors.accent,
              size: 32,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          Text(
            isOverdue ? 'Masa jeda sudah selesai' : 'Perjalananmu dijeda',
            textAlign: TextAlign.center,
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 20.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            isOverdue
                ? 'Lanjut kapan saja — jadwalmu sudah menunggu.'
                : pausedUntil != null
                ? 'Sampai ${_formatDate(pausedUntil)}. Tidak ada yang hilang, '
                      'semua bacaanmu tetap tersimpan.'
                : 'Tidak ada yang hilang, semua bacaanmu tetap tersimpan.',
            textAlign: TextAlign.center,
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),

          if (overview != null) ...[
            const SizedBox(height: QurafySpacing.space6),
            _buildProgressLine(context, overview!),
          ],

          if (todaySchedule != null) ...[
            const SizedBox(height: QurafySpacing.space4),
            _buildTodayLine(context, todaySchedule!),
          ],

          const SizedBox(height: QurafySpacing.space6),
          _buildSummaryCard(context, pausedUntil: pausedUntil),

          const SizedBox(height: QurafySpacing.space4),
          _buildEffectsCard(context),

          if (plan.pauses.length > 1) ...[
            const SizedBox(height: QurafySpacing.space4),
            _buildHistoryCard(context),
          ],

          const SizedBox(height: QurafySpacing.space8),

          SizedBox(
            width: double.infinity,
            child: QfButton(
              onPressed: onResume,
              variant: QfButtonVariant.primary,
              size: QfButtonSize.lg,
              label: isOverdue ? 'Lanjut' : 'Lanjut sekarang',
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          SizedBox(
            width: double.infinity,
            child: QfButton(
              onPressed: onExtend,
              variant: QfButtonVariant.secondary,
              size: QfButtonSize.lg,
              label: 'Perpanjang jeda',
            ),
          ),

          // Jadwal hari ini yang sudah selesai tidak ditawarkan lagi: hari itu
          // sudah tuntas, dan menyisakan tombolnya membuat layar seolah belum
          // mencatat bacaan yang baru saja diselesaikan.
          if (onReadToday != null && !isTodayCompleted) ...[
            const SizedBox(height: QurafySpacing.space3),
            TextButton(
              onPressed: onReadToday,
              style: TextButton.styleFrom(
                foregroundColor: colors.muted,
                minimumSize: const Size(0, 40),
              ),
              child: Text(
                'Tetap baca hari ini',
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressLine(BuildContext context, KhatamOverview overview) {
    final colors = context.colors;
    final typography = context.typography;
    final percent = (overview.progressPercentage / 100).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hari ${overview.currentDay} dari ${overview.totalDays}',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${overview.progressPercentage.round()}%',
              style: typography.caption.copyWith(
                color: colors.accent,
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space2),
        ClipRRect(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          child: LinearProgressIndicator(
            value: percent,
            minHeight: 6.0,
            backgroundColor: colors.edgeSoft,
            valueColor: AlwaysStoppedAnimation<Color>(colors.chart),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          'Progress dibekukan di sini sampai kamu lanjut lagi.',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  /// Keadaan bacaan hari ini, apa pun statusnya. Baris ini yang membuat layar
  /// ikut berubah begitu jadwal hari ini dituntaskan dari Reader.
  Widget _buildTodayLine(BuildContext context, KhatamSchedule schedule) {
    final colors = context.colors;
    final typography = context.typography;
    final isCompleted = schedule.isCompleted;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: isCompleted ? colors.accentSoft : colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCompleted
              ? colors.accent.withValues(alpha: 0.3)
              : colors.edge,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isCompleted ? LucideIcons.check : LucideIcons.bookOpen,
            size: 16,
            color: isCompleted ? colors.accent : colors.muted,
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCompleted
                      ? 'Bacaan hari ini sudah selesai'
                      : 'Bacaan hari ini masih terbuka',
                  style: typography.body.copyWith(
                    color: isCompleted ? colors.accent : colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isCompleted
                      ? 'Alhamdulillah. Hari ke-${schedule.dayNumber} tercatat '
                            'selesai.'
                      : 'Hari ke-${schedule.dayNumber} — ${schedule.formattedVerseRange}',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required DateTime? pausedUntil,
  }) {
    final colors = context.colors;
    final typography = context.typography;
    final runningPause = _runningPause;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space4,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edge, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (runningPause != null && pausedUntil != null) ...[
            _buildSummaryRow(
              context,
              icon: LucideIcons.calendarClock,
              label: 'Rentang jeda',
              value:
                  '${runningPause.startDate.day} ${_monthNames[runningPause.startDate.month - 1]}'
                  ' – ${_formatDate(pausedUntil)}'
                  '${_pauseLength > 0 ? ' ($_pauseLength hari)' : ''}',
            ),
            const SizedBox(height: QurafySpacing.space3),
            Divider(height: 1, color: colors.edgeSoft),
            const SizedBox(height: QurafySpacing.space3),
          ],
          if (pauseReason != null) ...[
            _buildSummaryRow(
              context,
              icon: LucideIcons.pencil,
              label: 'Alasan',
              value: pauseReason,
            ),
            const SizedBox(height: QurafySpacing.space3),
            Divider(height: 1, color: colors.edgeSoft),
            const SizedBox(height: QurafySpacing.space3),
          ],
          _buildSummaryRow(
            context,
            icon: LucideIcons.flag,
            label: 'Target khatam',
            value: null,
          ),
          const SizedBox(height: QurafySpacing.space2),
          Padding(
            padding: const EdgeInsets.only(left: 23.0),
            child: Row(
              children: [
                Text(
                  _formatDate(plan.targetDate),
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 12.5,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space2,
                  ),
                  child: Icon(
                    LucideIcons.arrowRight,
                    size: 14,
                    color: colors.muted,
                  ),
                ),
                Text(
                  _formatDate(_projectedTargetDate),
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String? value,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: colors.muted),
        const SizedBox(width: QurafySpacing.space2),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.0,
          ),
        ),
        if (value != null) ...[
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEffectsCard(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space4,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildEffectRow(
            context,
            icon: LucideIcons.hourglass,
            text: 'Rentetan harianmu dibekukan',
          ),
          const SizedBox(height: QurafySpacing.space3),
          _buildEffectRow(
            context,
            icon: LucideIcons.bookOpen,
            text: 'Tidak ada bacaan yang hilang, dan membaca tetap boleh',
          ),
          const SizedBox(height: QurafySpacing.space3),
          _buildEffectRow(
            context,
            icon: LucideIcons.bellOff,
            text: 'Tidak ada notifikasi selama jeda',
          ),
          const SizedBox(height: QurafySpacing.space3),
          _buildEffectRow(
            context,
            icon: LucideIcons.bellRing,
            text: 'Kami kabari kamu untuk kembali saat hari jeda berakhir',
          ),
        ],
      ),
    );
  }

  Widget _buildEffectRow(
    BuildContext context, {
    required IconData icon,
    required String text,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: colors.muted),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            text,
            style: typography.body.copyWith(
              color: colors.body,
              fontSize: 13.0,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryCard(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space4,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edge, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RIWAYAT JEDA',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          for (final pause in plan.pauses) ...[
            Row(
              children: [
                Icon(LucideIcons.pause, size: 13, color: colors.faint),
                const SizedBox(width: QurafySpacing.space2),
                Expanded(
                  child: Text(
                    'Jeda ${pause.sequence}',
                    style: typography.caption.copyWith(
                      color: colors.body,
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  _shortRange(pause),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
            if (pause != plan.pauses.last)
              const SizedBox(height: QurafySpacing.space3),
          ],
        ],
      ),
    );
  }
}
