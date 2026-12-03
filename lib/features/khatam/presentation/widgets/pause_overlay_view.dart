import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/plan_pause.dart';
import '../../domain/utils/plan_pause_calculator.dart';
import '../utils/plan_formatters.dart';
import 'pause_history_sheet.dart';

/// Lebar maksimum kolom konten supaya baris label–nilai tetap enak dibaca di
/// layar lebar; di layar sempit batas ini tidak berpengaruh.
const double _contentMaxWidth = 440.0;

/// Halaman penuh saat rencana dijeda.
///
/// Menggantikan isi Plan Detail, bukan menumpukinya: selama jeda tidak ada
/// target harian yang perlu dikejar, jadi yang ditampilkan adalah keadaan
/// perjalanan — sampai kapan, apa yang dibekukan, dan apa yang tidak hilang.
///
/// Tata visualnya memakai bahasa kartu yang sama dengan halaman Khatam Group:
/// permukaan putih, border tipis, sudut 12, dan satu bilah kemajuan hijau —
/// bukan hero gelap maupun blok warna besar.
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

  /// Awal jeda yang sedang berjalan: `startDate` dari pause **pertama** yang
  /// belum selesai (`shiftDays == 0`).
  ///
  /// Perpanjangan jeda menambah pause baru (sequence naik), bukan memperbarui
  /// pause lama. Agar rentang "sedang dijeda" tetap menampilkan awal jeda
  /// keseluruhan (mis. 12–20, bukan 15–20), awal diambil dari pause berjalan
  /// paling awal, bukan sekadar `pauses.last`.
  DateTime? get _runningPauseStart {
    for (final pause in plan.pauses) {
      if (pause.shiftDays == 0) return pause.startDate;
    }
    return _runningPause?.startDate;
  }

  int get _pauseLength {
    final start = _runningPauseStart;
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

  String _shortRange(BuildContext context, PlanPause pause) {
    final start = pause.startDate;
    final end = pause.endDate;
    final sameMonth = start.month == end.month && start.year == end.year;

    final startLabel = sameMonth
        ? '${start.day}'
        : formatLocalizedDayMonth(context, start);
    final endLabel = formatLocalizedDayMonth(context, end);
    return context.l10n.khatamPauseOverlayRangeDays(
      '$startLabel – $endLabel',
      pause.effectiveShiftDays,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOverdue = plan.isPauseOverdue;
    final pausedUntil = _pausedUntil;
    final isTodayCompleted = todaySchedule?.isCompleted ?? false;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space5,
        vertical: QurafySpacing.space5,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context, isOverdue: isOverdue),

              const SizedBox(height: QurafySpacing.space5),

              _buildStatusCard(
                context,
                isOverdue: isOverdue,
                pausedUntil: pausedUntil,
              ),

              const SizedBox(height: QurafySpacing.space3),

              _buildNotesCard(context, isTodayCompleted: isTodayCompleted),

              if (plan.pauses.length > 1) ...[
                const SizedBox(height: QurafySpacing.space3),
                _buildHistory(context),
              ],

              const SizedBox(height: QurafySpacing.space6),

              QfButton(
                onPressed: onResume,
                // Gelap, bukan hijau: aksi utama di fitur Khatam memakai
                // gradasi planSurface, sama seperti "Mulai grup".
                variant: QfButtonVariant.dark,
                size: QfButtonSize.lg,
                label: isOverdue
                    ? context.l10n.khatamPauseResumeCta
                    : context.l10n.khatamPauseResumeNowCta,
                expand: true,
              ),
              const SizedBox(height: QurafySpacing.space2),
              _buildQuietActions(context, isTodayCompleted: isTodayCompleted),
            ],
          ),
        ),
      ),
    );
  }

  /// Kepala halaman: judul + satu kalimat pengantar. Satu skala saja, seperti
  /// judul halaman lain di aplikasi.
  Widget _buildHeader(BuildContext context, {required bool isOverdue}) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isOverdue
              ? l10n.khatamPauseEndedTitle
              : l10n.khatamPauseOverlayPausedTitle,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontSize: 20.0,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          isOverdue
              ? l10n.khatamPauseOverlayResumeAnytime
              : l10n.khatamPauseOverlayNoTargets,
          style: typography.body.copyWith(
            color: colors.muted,
            fontSize: 13.0,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  /// Kartu keadaan utama — bahasa `GroupHistoryCard`: permukaan putih, border
  /// tipis, sudut 12, bayangan halus. Isinya: badge keadaan, tanggal, kemajuan,
  /// lalu fakta rentang & target.
  Widget _buildStatusCard(
    BuildContext context, {
    required bool isOverdue,
    required DateTime? pausedUntil,
  }) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final runningStart = _runningPauseStart;

    final rangeLabel = (runningStart != null && pausedUntil != null)
        ? l10n.khatamPauseOverlayRangeDays(
            '${formatLocalizedDayMonth(context, runningStart)} – '
            '${formatLocalizedShortDate(context, pausedUntil)}',
            _pauseLength,
          )
        : null;

    final title = pausedUntil != null
        ? (isOverdue
              ? l10n.khatamPauseOverlayEndedOn(
                  formatLocalizedShortDate(context, pausedUntil),
                )
              : l10n.khatamPauseOverlayReturnOn(
                  formatLocalizedShortDate(context, pausedUntil),
                ))
        : l10n.khatamPauseOverlayRunning;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 16.0,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              _StatusBadge(isOverdue: isOverdue),
            ],
          ),
          const SizedBox(height: QurafySpacing.space1),
          Text(
            rangeLabel ?? l10n.khatamPauseOverlayNoTargetShort,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
            ),
          ),

          if (overview != null) ...[
            const SizedBox(height: QurafySpacing.space4),
            _ProgressLine(overview: overview!),
          ],

          const SizedBox(height: QurafySpacing.space4),
          Container(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: QurafySpacing.space4),

          _FactRow(
            label: l10n.khatamPauseOverlayTargetLabel,
            trailing: _buildTargetTrailing(context),
          ),
        ],
      ),
    );
  }

  /// Tanggal target lama → target setelah jeda: lama dicoret, baru ditegaskan.
  Widget _buildTargetTrailing(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            formatLocalizedShortDate(context, plan.targetDate),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 13.0,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space2),
          child: Icon(LucideIcons.arrowRight, size: 13, color: colors.muted),
        ),
        Flexible(
          child: Text(
            formatLocalizedShortDate(context, _projectedTargetDate),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
  }

  /// Kartu catatan keadaan — bahasa kartu yang sama, daftar berikon di dalam.
  Widget _buildNotesCard(
    BuildContext context, {
    required bool isTodayCompleted,
  }) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final schedule = todaySchedule;

    final notes = <Widget>[
      if (schedule != null)
        _NoteRow(
          icon: isTodayCompleted ? LucideIcons.check : LucideIcons.bookOpen,
          iconColor: isTodayCompleted ? colors.accent : null,
          text: isTodayCompleted
              ? l10n.khatamPauseOverlayTodayDone(schedule.dayNumber)
              : l10n.khatamPauseOverlayTodayOpen(schedule.formattedVerseRange),
        ),
      _NoteRow(
        icon: LucideIcons.hourglass,
        text: l10n.khatamPauseOverlayStreakFrozen,
      ),
      _NoteRow(
        icon: LucideIcons.bookOpen,
        text: l10n.khatamPauseOverlayReadingAllowed,
      ),
      _NoteRow(
        icon: LucideIcons.bellOff,
        text: l10n.khatamPauseOverlayNoNotifications,
      ),
    ];

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.khatamPauseOverlayDuringPause,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 15.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const SizedBox(height: QurafySpacing.space3),
            notes[i],
          ],
        ],
      ),
    );
  }

  /// Riwayat jeda sebagai satu baris ringkas. Bisa diketuk untuk membuka daftar
  /// lengkapnya — ringkasannya saja sering belum cukup saat jedanya menumpuk.
  Widget _buildHistory(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final last = plan.pauses.last;

    return _Card(
      onTap: () => PauseHistorySheet.show(context, pauses: plan.pauses),
      child: Row(
        children: [
          Icon(LucideIcons.history, size: 16.0, color: colors.faint),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Text(
              l10n.khatamPauseOverlayHistory(
                plan.pauses.length,
                _shortRange(context, last),
              ),
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Icon(LucideIcons.chevronRight, size: 16.0, color: colors.faint),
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
      fontSize: 13.0,
      fontWeight: FontWeight.w600,
    );

    // `Wrap` supaya dua tautan ini turun baris di layar sempit, bukan meluber.
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton(
          onPressed: onExtend,
          style: TextButton.styleFrom(
            foregroundColor: colors.muted,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space3,
            ),
          ),
          child: Text(context.l10n.khatamPauseExtendCta, style: style),
        ),
        // Jadwal hari ini yang sudah selesai tidak ditawarkan lagi: hari itu
        // sudah tuntas, dan menyisakan tombolnya membuat layar seolah belum
        // mencatat bacaan yang baru saja diselesaikan.
        if (onReadToday != null && !isTodayCompleted)
          TextButton(
            onPressed: onReadToday,
            style: TextButton.styleFrom(
              foregroundColor: colors.muted,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
              ),
            ),
            child: Text(
              context.l10n.khatamPauseOverlayKeepReadingToday,
              style: style,
            ),
          ),
      ],
    );
  }
}

/// Kartu putih dasar — bahasa `GroupHistoryCard`: border tipis, sudut 12,
/// bayangan sangat halus. Dipakai seragam untuk semua blok di layar ini.
///
/// Bila [onTap] diisi, kartu ikut bisa diketuk — riaknya menutupi seluruh
/// permukaan dengan sudut yang sama, jadi tidak ada sudut yang "bocor".
class _Card extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _Card({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
        // Satu sumber dengan kartu lain (`qfCardShadow`).
        boxShadow: qfCardShadow(context),
      ),
      child: child,
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        child: card,
      ),
    );
  }
}

/// Badge keadaan jeda — pill, hijau lembut saat aktif, netral saat menunggu.
class _StatusBadge extends StatelessWidget {
  final bool isOverdue;

  const _StatusBadge({required this.isOverdue});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final bg = isOverdue ? colors.accentSoft : colors.edgeSoft;
    final fg = isOverdue ? colors.accent : colors.muted;
    final icon = isOverdue ? LucideIcons.circlePlay : LucideIcons.circlePause;
    final label = isOverdue
        ? context.l10n.khatamPauseStatusReady
        : context.l10n.homeSchedulePaused;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.0, color: fg),
          const SizedBox(width: 4.0),
          Text(
            label,
            style: typography.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bilah kemajuan — pola sama dengan `GroupHistoryCard._ProgressLine`: label
/// porsi kiri, persen kanan, bar hijau tipis di bawahnya.
class _ProgressLine extends StatelessWidget {
  final KhatamOverview overview;

  const _ProgressLine({required this.overview});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final clamped = (overview.progressPercentage / 100).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                context.l10n.khatamProgressDayOfTotal(
                  overview.currentDay,
                  overview.totalDays,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              '${overview.progressPercentage.round()}%',
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6.0),
        ClipRRect(
          borderRadius: BorderRadius.circular(100.0),
          child: Stack(
            children: [
              Container(height: 5.0, color: colors.edgeSoft),
              FractionallySizedBox(
                widthFactor: clamped,
                child: Container(height: 5.0, color: colors.accent),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Baris label–nilai di dalam kartu: label muted kiri, isi tegas kanan.
class _FactRow extends StatelessWidget {
  final String label;
  final Widget trailing;

  const _FactRow({required this.label, required this.trailing});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.body.copyWith(color: colors.muted, fontSize: 13.5),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: trailing),
        ),
      ],
    );
  }
}

/// Baris catatan berikon: ikon tipis + teks, di dalam kartu.
class _NoteRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? iconColor;

  const _NoteRow({required this.icon, required this.text, this.iconColor});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.0),
          child: Icon(icon, size: 16.0, color: iconColor ?? colors.muted),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            text,
            style: typography.body.copyWith(
              color: colors.body,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
