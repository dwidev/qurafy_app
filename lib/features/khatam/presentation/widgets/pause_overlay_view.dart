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
    final isOverdue = plan.isPauseOverdue;
    final pausedUntil = _pausedUntil;
    final isTodayCompleted = todaySchedule?.isCompleted ?? false;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space6,
        QurafySpacing.space6,
        QurafySpacing.space6,
        QurafySpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, isOverdue: isOverdue, pausedUntil: pausedUntil),

          if (overview != null) ...[
            const SizedBox(height: QurafySpacing.space6),
            _buildProgress(context, overview!),
          ],

          const SizedBox(height: QurafySpacing.space6),
          _buildSummary(context, pausedUntil: pausedUntil),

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

  Widget _buildHeader(
    BuildContext context, {
    required bool isOverdue,
    required DateTime? pausedUntil,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.10),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isOverdue ? LucideIcons.circlePlay : LucideIcons.circlePause,
            color: colors.accent,
            size: 28,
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
      ],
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

  /// Satu-satunya card di layar ini: angka yang perlu dibaca sekali pandang.
  Widget _buildSummary(BuildContext context, {required DateTime? pausedUntil}) {
    final colors = context.colors;
    final typography = context.typography;
    final runningPause = _runningPause;
    // Alasan dibaca dari data server, bukan dari state layar: jeda yang dibuat
    // di sesi lain tetap menampilkan alasannya.
    final reasonLabel = runningPause?.reasonDisplay;

    final rangeLabel = (runningPause != null && pausedUntil != null)
        ? '${runningPause.startDate.day} ${_monthNames[runningPause.startDate.month - 1]}'
              ' – ${_formatDate(pausedUntil)}'
              '${_pauseLength > 0 ? ' · $_pauseLength hari' : ''}'
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space2,
        vertical: QurafySpacing.space2,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        // border: Border.all(color: colors.edge, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          if (rangeLabel != null) ...[
            _buildSummaryRow(context, label: 'Rentang jeda', value: rangeLabel),
            _buildDivider(context),
          ],
          if (reasonLabel != null) ...[
            _buildSummaryRow(context, label: 'Alasan', value: reasonLabel),
            _buildDivider(context),
          ],
          _buildSummaryRow(
            context,
            label: 'Target khatam',
            value: null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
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
                    size: 13,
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

  Widget _buildDivider(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
    child: Divider(height: 1, color: context.colors.edgeSoft),
  );

  Widget _buildSummaryRow(
    BuildContext context, {
    required String label,
    required String? value,
    Widget? child,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child:
                child ??
                Text(
                  value ?? '',
                  textAlign: TextAlign.right,
                  style: typography.caption.copyWith(
                    color: colors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
          ),
        ),
      ],
    );
  }

  /// Catatan keadaan, dikumpulkan dalam satu card bergradasi seperti kartu
  /// bacaan di Home: elemen berikon mendapat satu bidang gelap yang tenang,
  /// bukan deretan baris yang berserakan di atas kertas.
  Widget _buildNotes(BuildContext context, {required bool isTodayCompleted}) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final schedule = todaySchedule;

    return Container(
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF26292E), Color(0xFF141517)]
              : const [Color(0xFF2A2D33), Color(0xFF111315)],
        ),
        border: Border.all(
          color: isDark
              ? colors.edge.withValues(alpha: 0.7)
              : Colors.white.withValues(alpha: 0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SELAMA JEDA',
            style: typography.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          if (schedule != null) ...[
            _buildNoteRow(
              context,
              icon: isTodayCompleted ? LucideIcons.check : LucideIcons.bookOpen,
              iconColor: isTodayCompleted ? colors.accent : colors.faint,
              text: isTodayCompleted
                  ? 'Bacaan hari ini sudah selesai — hari ke-${schedule.dayNumber} '
                        'tercatat'
                  : 'Bacaan hari ini masih terbuka: ${schedule.formattedVerseRange}',
            ),
            const SizedBox(height: QurafySpacing.space3),
          ],
          _buildNoteRow(
            context,
            icon: LucideIcons.hourglass,
            text: 'Rentetan harianmu dibekukan',
          ),
          const SizedBox(height: QurafySpacing.space3),
          _buildNoteRow(
            context,
            icon: LucideIcons.bookOpen,
            text: 'Membaca tetap boleh, tidak ada yang hilang',
          ),
          const SizedBox(height: QurafySpacing.space3),
          _buildNoteRow(
            context,
            icon: LucideIcons.bellOff,
            text:
                'Tanpa notifikasi selama jeda — kami kabari saat jeda berakhir',
          ),
        ],
      ),
    );
  }

  Widget _buildNoteRow(
    BuildContext context, {
    required IconData icon,
    required String text,
    Color? iconColor,
  }) {
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 15,
          color: iconColor ?? Colors.white.withValues(alpha: 0.6),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            text,
            style: typography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 13.0,
              height: 1.4,
            ),
          ),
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
        Text(
          'RIWAYAT JEDA',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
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
                _shortRange(pause),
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
}
