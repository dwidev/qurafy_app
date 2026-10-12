import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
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
    this.onOpenSchedule,
    this.onCountdownComplete,
  });

  String _getMonthName(int month) {
    const months = [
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
    if (month >= 1 && month <= 12) {
      return months[month - 1];
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Plan `upcoming` belum punya jadwal hari ini — jangan tampilkan
    // "Memuat jadwal..." atau metrik bawaan (1–1, Juz 1, ~15 mnt) yang menyesatkan.
    if (plan.isUpcoming) {
      return _UpcomingSurface(
        startDate: plan.startDate,
        getMonthName: _getMonthName,
        onCountdownComplete: onCountdownComplete,
      );
    }

    final scheduleVerseRange =
        schedule?.formattedVerseRange ?? 'Memuat jadwal...';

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
                      ? 'JADWAL TERLEWAT • PERLU PENYESUAIAN'
                      : 'HARI KE-${schedule?.dayNumber ?? daysDone} • ${scheduleStatus.toUpperCase()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.0,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (schedule?.scheduledDate != null)
                Text(
                  '${schedule!.scheduledDate.day} ${_getMonthName(schedule!.scheduledDate.month)}',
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
                        'HALAMAN',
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
                          'JUZ',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 9.0,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Juz ${schedule?.startPosition.juz ?? 1}',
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
                          'ESTIMASI',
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
                              : '~15 mnt',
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
            GestureDetector(
              onTap: () {
                ReadingSessionHistorySheet.show(
                  context,
                  scheduleId: schedule!.id,
                  dayNumber: schedule!.dayNumber,
                  scheduleTitle: schedule!.formattedVerseRange,
                  totalDurationMinutes: schedule!.totalSessionMinutes,
                  onContinueReading: () => onOpenSchedule?.call(schedule!),
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.history,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${schedule!.sessionCount} Sesi Tercatat • ${schedule!.totalSessionMinutes} mnt${schedule!.lastReadPosition != null ? " (Terakhir: ${schedule!.lastReadPosition!.surahNameId.isNotEmpty ? schedule!.lastReadPosition!.surahNameId : 'Ayat'}: ${schedule!.lastReadPosition!.verse})" : ""}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: isLocked
                ? ElevatedButton(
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
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.refreshCw,
                          size: 16,
                          color: Colors.black,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Sesuaikan Jadwal',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                  )
                : (schedule != null && schedule!.isCompleted)
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.accent.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.checkCircle2,
                              size: 17,
                              color: colors.accent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Target Hari Ini Selesai',
                              style: typography.body.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.0,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Alhamdulillah',
                          style: typography.caption.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.0,
                          ),
                        ),
                      ],
                    ),
                  )
                : ElevatedButton(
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
                          ? 'Lanjutkan Membaca'
                          : 'Mulai Membaca',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                      ),
                    ),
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
  final String Function(int month) getMonthName;
  final VoidCallback? onCountdownComplete;

  const _UpcomingSurface({
    required this.startDate,
    required this.getMonthName,
    this.onCountdownComplete,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final startStr =
        '${startDate.day} ${getMonthName(startDate.month)} ${startDate.year}';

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
            child: const Text(
              'BELUM DIMULAI',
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
                  'Jadwal harianmu belum tersedia',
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
            'Bacaan pertamamu dimulai pada $startStr.',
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
          child: _CountdownUnit(value: _pad(_days), label: 'Hari'),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _CountdownUnit(value: _pad(_hours), label: 'Jam'),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _CountdownUnit(value: _pad(_minutes), label: 'Menit'),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _CountdownUnit(value: _pad(_seconds), label: 'Detik'),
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
