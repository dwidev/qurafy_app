import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_session_history_row.dart';
import '../../../../core/widgets/sheets/reading_session_formatter.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/widgets/trophy_badge.dart';
import '../utils/plan_formatters.dart';
import 'reading_session_history_sheet.dart';
import 'recovery_plan_sheet.dart';

class TodayScheduleHeroCard extends StatelessWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;
  final KhatamSchedule? schedule;
  final int daysDone;
  final String scheduleStatus;
  final bool isLocked;
  final void Function(KhatamSchedule schedule)? onOpenSchedule;

  /// Lencana yang baru terbuka hari ini. Ditampilkan sebagai satu baris kaca
  /// di dalam kartu target, tepat di atas status "Target hari ini selesai".
  final List<MilestoneTrophy> unlockedTrophies;
  final VoidCallback? onMilestonesTap;

  /// Dipanggil sekali ketika hitung mundur plan `upcoming` selesai (mencapai
  /// nol), supaya halaman bisa memuat ulang overview dan kartu berubah dari
  /// "belum dimulai" ke tampilan aktif.
  final VoidCallback? onCountdownComplete;

  const TodayScheduleHeroCard({
    super.key,
    required this.plan,
    this.overview,
    this.schedule,
    required this.daysDone,
    required this.scheduleStatus,
    required this.isLocked,
    this.unlockedTrophies = const [],
    this.onMilestonesTap,
    this.onOpenSchedule,
    this.onCountdownComplete,
  });

  /// Buka riwayat sesi jadwal ini. Dipisah dari `onTap` agar promosi
  /// non-null [schedule] berlaku untuk seluruh argumen (bukan `!` berulang).
  void _openSessionHistory(BuildContext context, KhatamSchedule s) {
    ReadingSessionHistorySheet.show(
      context,
      scheduleId: s.id,
      dayNumber: s.dayNumber,
      scheduleTitle: s.formattedVerseRange,
      sessionCount: s.sessionCount,
      totalDurationMinutes: s.totalSessionMinutes,
      lastReadPositionText: s.lastReadPosition == null
          ? null
          : ReadingSessionFormatter.positionText(
              s.lastReadPosition,
              context: context,
            ),
      onContinueReading: () => onOpenSchedule?.call(s),
    );
  }

  DateTime? _nextResumeDate() {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final upcoming = (overview?.schedules ?? const <KhatamSchedule>[])
        .where((s) => s.scheduledDate.isAfter(day))
        .toList();
    if (upcoming.isEmpty) return null;
    upcoming.sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
    return upcoming.first.scheduledDate;
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final l10n = context.l10n;
    // Plan `upcoming` belum punya jadwal hari ini — jangan tampilkan
    // "Memuat jadwal..." atau metrik bawaan (1–1, Juz 1, ~15 mnt) yang menyesatkan.
    if (plan.isUpcoming) {
      return _UpcomingSurface(
        startDate: plan.startDate,
        onCountdownComplete: onCountdownComplete,
      );
    }

    // Plan sudah termuat tapi hari ini tidak ada jadwal (mis. hari haid selesai
    // dan jadwal dihapus lalu dimulai lagi H+1): bukan "Memuat jadwal...".
    if (schedule == null) {
      return _RestAfterHaidSurface(resumeDate: _nextResumeDate());
    }

    final scheduleVerseRange =
        schedule?.formattedVerseRange ?? l10n.khatamHeroLoadingSchedule;

    return QfPlanSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  isLocked
                      ? l10n.khatamHeroNeedsAdjustment
                      : l10n.khatamHeroDayStatus(
                          schedule?.dayNumber ?? daysDone,
                          scheduleStatus,
                        ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (schedule?.scheduledDate != null)
                Text(
                  formatLocalizedDayMonth(context, schedule!.scheduledDate),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  scheduleVerseRange,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 21.0,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (schedule != null &&
                  schedule!.formattedArabicSurahName.isNotEmpty) ...[
                const SizedBox(width: 10),
                Text(
                  schedule!.formattedArabicSurahName,
                  textDirection: TextDirection.rtl,
                  style: typography.arabic.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 18.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.khatamMetricPageUpper,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 9.0,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${schedule?.startPosition.page ?? 1}–${schedule?.endPosition.page ?? 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.khatamMetricJuzUpper,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 9.0,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.khatamJuzNumber(
                            schedule?.startPosition.juz ?? 1,
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.khatamMetricEstimateUpper,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 9.0,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          schedule?.estimatedReading != null
                              ? '~${schedule!.estimatedReading}'
                              : l10n.khatamMinutesShort(15),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (schedule != null &&
              !schedule!.isCompleted &&
              schedule!.hasSessions) ...[
            const SizedBox(height: 10),
            QfSessionHistoryRow(
              label: ReadingSessionFormatter.summaryLabel(
                sessionCount: schedule!.sessionCount,
                totalDurationMinutes: schedule!.totalSessionMinutes,
                lastReadPosition: schedule!.lastReadPosition,
                context: context,
              ),
              onTap: () => _openSessionHistory(context, schedule!),
            ),
          ],
          if (unlockedTrophies.isNotEmpty) ...[
            const SizedBox(height: 12),
            _UnlockedMilestoneCard(
              trophies: unlockedTrophies,
              onTap: onMilestonesTap,
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: isLocked
                ? SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => RecoveryPlanSheet.show(
                        context,
                        plan: plan,
                        overview: overview,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            LucideIcons.refreshCw,
                            size: 16,
                            color: Colors.black,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.homeAdjustScheduleCta,
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : (schedule != null && schedule!.isCompleted)
                ? // Status selesai: teks di tengah dengan ikon check kecil.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        LucideIcons.check,
                        size: 16,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.khatamHeroTodayComplete,
                        style: typography.body.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.0,
                        ),
                      ),
                    ],
                  )
                : SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: schedule != null
                          ? () => onOpenSchedule?.call(schedule!)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        (schedule != null && schedule!.hasSessions)
                            ? l10n.homeContinueReading
                            : l10n.homeStartReading,
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Satu baris kaca lencana baru di dalam kartu target.
///
/// Kalau ada beberapa lencana, ikonnya ditumpuk seperti avatar melingkar dan
/// judulnya menjadi "Ada N pencapaian baru". Ketuk untuk membuka overlay
/// carousel yang memuat semuanya.
class _UnlockedMilestoneCard extends StatelessWidget {
  final List<MilestoneTrophy> trophies;
  final VoidCallback? onTap;

  const _UnlockedMilestoneCard({required this.trophies, this.onTap});

  static const int _maxBadges = 3;
  static const double _overlap = 18.0;
  static const double _badgeSize = 26.0;

  @override
  Widget build(BuildContext context) {
    if (trophies.isEmpty) return const SizedBox.shrink();

    final shown = trophies.take(_maxBadges).toList(growable: false);
    final l10n = context.l10n;
    final title = trophies.length == 1
        ? trophies.first.title
        : l10n.khatamHeroNewAchievements(trophies.length);

    return Semantics(
      button: onTap != null,
      label: l10n.khatamSemanticsOpenAchievements(title),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 7.0),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: _badgeSize + (shown.length - 1) * _overlap,
                // TrophyBadge berasio 48:56; beri tinggi penuh supaya ujung
                // bawah shield tidak terpotong.
                height: _badgeSize * 56.0 / 48.0,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < shown.length; i++)
                      Positioned(
                        left: i * _overlap,
                        child: TrophyBadge(
                          target: shown[i].target,
                          tier: shown[i].tier,
                          achieved: true,
                          size: _badgeSize,
                          shape: shown[i].shape,
                          icon: shown[i].icon,
                          customLabel: shown[i].customLabel,
                          imageAsset: shown[i].imageAsset,
                          crownCount: shown[i].crownCount,
                          juzLevel: shown[i].juzLevel,
                          activityLevel: shown[i].activityLevel,
                          streakLevel: shown[i].streakLevel,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 14.0,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu "hari ini" saat plan aktif tetapi hari ini tidak ada jadwal (hari
/// haid selesai): tenang dan jujur tanpa CTA baca yang menyesatkan.
class _RestAfterHaidSurface extends StatelessWidget {
  final DateTime? resumeDate;

  const _RestAfterHaidSurface({this.resumeDate});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final l10n = context.l10n;

    return QfPlanSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              l10n.khatamHeroHaidRestUpper,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.0,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.khatamHeroHaidRestTitle,
            style: typography.heading.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 21.0,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            resumeDate == null
                ? l10n.khatamHeroHaidRestSubtitleNoDate
                : l10n.khatamHeroHaidRestSubtitle(
                    formatLocalizedShortDate(context, resumeDate!),
                  ),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu "hari ini" saat plan belum dimulai (`upcoming`).
///
/// Alih-alih menampilkan jadwal kosong ("Memuat jadwal...", metrik 1–1),
/// kartu ini menyampaikan satu hal jujur: belum ada bacaan hari ini karena
/// rencana baru dimulai pada tanggal tertentu.
class _UpcomingSurface extends StatelessWidget {
  final DateTime startDate;
  final VoidCallback? onCountdownComplete;

  const _UpcomingSurface({required this.startDate, this.onCountdownComplete});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final l10n = context.l10n;
    final startStr = formatLocalizedShortDate(context, startDate);

    return QfPlanSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              l10n.khatamHeroNotStartedUpper,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.0,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  l10n.khatamHeroNoScheduleTitle,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 21.0,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.khatamHeroFirstReadingStarts(startStr),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          // Hitung mundur dipisah ke widget sendiri supaya detak per detik
          // hanya me-rebuild countdown, bukan seluruh kartu.
          _Countdown(startDate: startDate, onComplete: onCountdownComplete),
        ],
      ),
    );
  }
}

/// Hitung mundur realtime (hari/jam/menit/detik) yang berdetak tiap detik.
///
/// Dibungkus sebagai StatefulWidget tersendiri sehingga `setState` per detik
/// hanya membangun ulang widget ini — bagian statis kartu (judul, tanggal)
/// tidak ikut di-rebuild setiap detik.
class _Countdown extends StatefulWidget {
  final DateTime startDate;
  final VoidCallback? onComplete;

  const _Countdown({required this.startDate, this.onComplete});

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _timer;

  /// Titik akhir hitung mundur — **ditetapkan sekali** saat widget dibuat.
  /// Penting: ini harus fixed, bukan dihitung ulang tiap detik, karena kalau
  /// dihitung ulang sebagai "sekarang + X" maka selisihnya tidak pernah
  /// berkurang dan countdown macet.
  late final DateTime _end;

  Duration _remaining = Duration.zero;

  /// Penanda supaya callback selesai hanya dipicu sekali, bukan tiap detik
  /// setelah hitung mundur mencapai nol.
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _end = DateTime(
      widget.startDate.year,
      widget.startDate.month,
      widget.startDate.day,
    );
    _updateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(_updateRemaining);
    });
  }

  void _updateRemaining() {
    // Selisih dari SEKARANG (jam/menit/detik real), bukan tengah malam —
    // supaya detik benar-benar berkurang setiap detik.
    final now = DateTime.now();
    _remaining = _end.isAfter(now) ? _end.difference(now) : Duration.zero;

    if (!_completed && _remaining == Duration.zero) {
      _completed = true;
      _timer?.cancel();
      widget.onComplete?.call();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _days => _remaining.inDays;
  int get _hours => _remaining.inHours % 24;
  int get _minutes => _remaining.inMinutes % 60;
  int get _seconds => _remaining.inSeconds % 60;

  /// Nol di depan untuk unit jam/menit/detik (mis. "04", "07", "09").
  String _pad(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _CountdownUnit(
            value: _pad(_days),
            label: context.l10n.khatamCountdownDays,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _CountdownUnit(
            value: _pad(_hours),
            label: context.l10n.khatamCountdownHours,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _CountdownUnit(
            value: _pad(_minutes),
            label: context.l10n.khatamCountdownMinutes,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _CountdownUnit(
            value: _pad(_seconds),
            label: context.l10n.khatamCountdownSeconds,
          ),
        ),
      ],
    );
  }
}

/// Satu sel hitung mundur: angka besar + label kecil di bawahnya.
///
/// Angka memakai huruf angka tabular (`fontFeatures`) supaya lebarnya tetap
/// sehingga detik yang berganti tidak membuat sel "melompat".
class _CountdownUnit extends StatelessWidget {
  final String value;
  final String label;

  const _CountdownUnit({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20.0,
              fontWeight: FontWeight.bold,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 10.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
