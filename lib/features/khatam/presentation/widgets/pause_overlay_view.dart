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
///
/// Susunannya sengaja tanpa kotak-kotak: satu hero banner di puncak (satu-
/// satunya elemen bergradasi di layar ini), lalu baris-baris tenang di atas
/// kertas. Yang perlu dibaca cepat naik ke atas, sisanya jadi catatan kecil.
class PauseOverlayView extends StatelessWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;
  final KhatamSchedule? todaySchedule;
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

  String _shortDate(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]}';

  String _pauseRangeLabel(PlanPause pause) {
    final start = pause.startDate;
    final end = pause.endDate;
    final startsSameMonth = start.month == end.month && start.year == end.year;

    return '${startsSameMonth ? '${start.day}' : _shortDate(start)} – '
        '${_shortDate(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final pausedUntil = _pausedUntil;
    final isOverdue = plan.isPauseOverdue;
    final isTodayCompleted = todaySchedule?.isCompleted ?? false;
    final reason = _runningPause?.reasonDisplay;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHero(context, isOverdue: isOverdue, pausedUntil: pausedUntil),

          if (overview != null) ...[
            const SizedBox(height: QurafySpacing.space6),
            _buildProgress(context, overview!),
          ],

          const SizedBox(height: QurafySpacing.space6),
          _buildTarget(context),

          if (reason != null) ...[
            const SizedBox(height: QurafySpacing.space4),
            _buildReason(context, reason),
          ],

          const SizedBox(height: QurafySpacing.space6),
          _buildNotes(context, isTodayCompleted: isTodayCompleted),

          if (plan.pauses.length > 1) ...[
            const SizedBox(height: QurafySpacing.space6),
            _buildHistory(context),
          ],

          const SizedBox(height: QurafySpacing.space8),

          QfButton(
            onPressed: onResume,
            variant: QfButtonVariant.primary,
            size: QfButtonSize.lg,
            label: isOverdue ? 'Lanjut' : 'Lanjut sekarang',
          ),
          const SizedBox(height: QurafySpacing.space1),
          _buildQuietActions(context, isTodayCompleted: isTodayCompleted),
        ],
      ),
    );
  }

  /// Satu-satunya elemen bergradasi di layar ini (§7.7): judul rencana tetap
  /// memakai `font-voice`, sama seperti hero banner di Dashboard.
  Widget _buildHero(
    BuildContext context, {
    required bool isOverdue,
    required DateTime? pausedUntil,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    final subtitle = isOverdue
        ? 'Masa jeda sudah selesai — lanjut kapan saja.'
        : pausedUntil != null
        ? 'Dijeda sampai ${_formatDate(pausedUntil)}'
        : 'Sedang dijeda';

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroGradientStart, colors.heroGradientEnd],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isOverdue ? LucideIcons.circlePlay : LucideIcons.pause,
                      size: 11,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isOverdue ? 'SIAP LANJUT' : 'MODE JEDA',
                      style: typography.caption.copyWith(
                        color: colors.accent,
                        fontSize: 10.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            plan.name,
            style: typography.fontVoice.copyWith(
              color: colors.ink,
              fontSize: 22.0,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
          const SizedBox(height: QurafySpacing.space1),
          Text(
            subtitle,
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          if (_pauseLength > 0) ...[
            const SizedBox(height: QurafySpacing.space3),
            Text(
              '$_pauseLength hari istirahat · tidak ada bacaan yang hilang',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgress(BuildContext context, KhatamOverview overview) {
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
        const SizedBox(height: QurafySpacing.space3),
        ClipRRect(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          child: LinearProgressIndicator(
            value: percent,
            minHeight: 5.0,
            backgroundColor: colors.edgeSoft,
            valueColor: AlwaysStoppedAnimation<Color>(colors.chart),
          ),
        ),
      ],
    );
  }

  Widget _buildTarget(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(context, 'Target khatam'),
        const SizedBox(height: QurafySpacing.space2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              _formatDate(_projectedTargetDate),
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w700,
                fontSize: 19.0,
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              'dari ${_shortDate(plan.targetDate)}',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 12.0,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space1),
        Text(
          'Pergeseran ini baru berlaku setelah kamu lanjut.',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _buildReason(BuildContext context, String reason) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(context, 'Alasan'),
        const SizedBox(height: QurafySpacing.space2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.pencil, size: 14, color: colors.muted),
            const SizedBox(width: QurafySpacing.space2),
            Expanded(
              child: Text(
                reason,
                style: typography.body.copyWith(
                  color: colors.body,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Catatan keadaan — tanpa kotak, hanya ikon tipis dan teks.
  Widget _buildNotes(BuildContext context, {required bool isTodayCompleted}) {
    final colors = context.colors;
    final schedule = todaySchedule;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (schedule != null) ...[
          _buildNoteRow(
            context,
            icon: isTodayCompleted ? LucideIcons.check : LucideIcons.bookOpen,
            iconColor: isTodayCompleted ? colors.accent : null,
            text: isTodayCompleted
                ? 'Bacaan hari ke-${schedule.dayNumber} sudah selesai, '
                      'Alhamdulillah'
                : 'Bacaan hari ini masih terbuka: '
                      '${schedule.formattedVerseRange}',
          ),
          const SizedBox(height: QurafySpacing.space3),
        ],
        _buildNoteRow(
          context,
          icon: LucideIcons.hourglass,
          text: 'Rentetan harianmu dibekukan di sini',
        ),
        const SizedBox(height: QurafySpacing.space3),
        _buildNoteRow(
          context,
          icon: LucideIcons.bookOpen,
          text: 'Membaca tetap boleh — tidak ada yang hilang',
        ),
        const SizedBox(height: QurafySpacing.space3),
        _buildNoteRow(
          context,
          icon: LucideIcons.bellOff,
          text: 'Kami kabari kamu saat masa jeda berakhir',
        ),
      ],
    );
  }

  Widget _buildHistory(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(context, 'Riwayat jeda'),
        const SizedBox(height: QurafySpacing.space3),
        for (final pause in plan.pauses) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jeda ${pause.sequence}',
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${_pauseRangeLabel(pause)} · ${pause.effectiveShiftDays} hari',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ],
          ),
          if (pause != plan.pauses.last)
            const SizedBox(height: QurafySpacing.space2),
        ],
      ],
    );
  }

  /// Perpanjang dan tetap-baca setara: keduanya pilihan sadar, bukan aksi
  /// utama. Karena itu keduanya jadi tautan tenang, bukan tombol kedua.
  Widget _buildQuietActions(
    BuildContext context, {
    required bool isTodayCompleted,
  }) {
    final colors = context.colors;
    final typography = context.typography;
    final style = typography.caption.copyWith(
      color: colors.muted,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextButton(
          onPressed: onExtend,
          style: TextButton.styleFrom(
            foregroundColor: colors.muted,
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space3,
            ),
          ),
          child: Text('Perpanjang jeda', style: style),
        ),
        // Jadwal hari ini yang sudah selesai tidak ditawarkan lagi: hari itu
        // sudah tuntas, dan menyisakan tombolnya membuat layar seolah belum
        // mencatat bacaan yang baru saja diselesaikan.
        if (onReadToday != null && !isTodayCompleted) ...[
          Container(width: 1, height: 12, color: colors.edge),
          TextButton(
            onPressed: onReadToday,
            style: TextButton.styleFrom(
              foregroundColor: colors.muted,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
              ),
            ),
            child: Text('Tetap baca hari ini', style: style),
          ),
        ],
      ],
    );
  }

  Widget _buildLabel(BuildContext context, String text) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      text.toUpperCase(),
      style: typography.caption.copyWith(
        color: colors.faint,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
      ),
    );
  }

  Widget _buildNoteRow(
    BuildContext context, {
    required IconData icon,
    required String text,
    Color? iconColor,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: iconColor ?? colors.faint),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            text,
            style: typography.body.copyWith(
              color: colors.body,
              fontSize: 13.0,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
