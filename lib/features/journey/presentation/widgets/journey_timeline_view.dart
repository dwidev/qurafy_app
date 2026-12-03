import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/habit_icon.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_habit_check_dot.dart';
import '../../domain/entities/calendar_month.dart';

/// Tampilan timeline harian yang super clean, modern, dan bernapas lega.
///
/// Membaca jadwal dari [CalendarDay] (data asli API), bukan dummy. Setiap
/// schedule jadi satu kartu; kolom kiri menampilkan jam sholat (dari
/// `prayerWindow`) atau jam porsi grup (`startTime`).
class JourneyTimelineView extends StatelessWidget {
  final DateTime selectedDate;
  final CalendarDay day;

  /// `null` → habit tidak bisa dicentang (mis. tanggal masa depan, karena
  /// `PUT /habits/:id/entries/:date` menolak tanggal depan, §12.4).
  final ValueChanged<CalendarHabit>? onHabitToggle;

  /// Habit yang request simpannya masih berjalan — barisnya dikunci agar tidak
  /// terkirim dua kali.
  final Set<String> busyHabitIds;

  const JourneyTimelineView({
    super.key,
    required this.selectedDate,
    required this.day,
    this.onHabitToggle,
    this.busyHabitIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final schedules = day.schedules;
    final habits = day.habits;

    if (schedules.isEmpty && habits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 48.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48.0,
                height: 48.0,
                decoration: BoxDecoration(
                  color: colors.paper,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                ),
                child: Icon(
                  LucideIcons.calendarCheck2,
                  size: 20.0,
                  color: colors.muted,
                ),
              ),
              const SizedBox(height: 12.0),
              Text(
                context.l10n.journeyNoScheduleTitle,
                style: typography.body.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                context.l10n.journeyNoScheduleBody,
                textAlign: TextAlign.center,
                style: typography.caption.copyWith(
                  fontSize: 12.0,
                  color: colors.muted,
                ),
              ),
              const SizedBox(height: 16.0),
              InkWell(
                onTap: () => context.go(AppRouter.quranReaderPath),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14.0,
                    vertical: 7.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.bookOpen, size: 13.0, color: colors.ink),
                      const SizedBox(width: 6.0),
                      Text(
                        context.l10n.journeyOpenQuran,
                        style: typography.caption.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 32.0),
      itemCount: schedules.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (schedules.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: _DailySummaryCard(
                    day: day,
                    colors: colors,
                    typography: typography,
                  ),
                ),
              if (habits.isNotEmpty)
                _HabitsSection(
                  habits: habits,
                  colors: colors,
                  typography: typography,
                  onToggle: onHabitToggle,
                  busyHabitIds: busyHabitIds,
                ),
            ],
          );
        }
        return _TimelineRow(
          schedule: schedules[index - 1],
          colors: colors,
          typography: typography,
        );
      },
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final CalendarDaySchedule schedule;
  final dynamic colors;
  final dynamic typography;

  const _TimelineRow({
    required this.schedule,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    final timeLabel = _timeLabel(schedule);
    final periodLabel = _periodLabel(context, schedule);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Kolom Jam & Waktu Sholat di Kiri
            SizedBox(
              width: 52.0,
              child: Padding(
                padding: const EdgeInsets.only(top: 10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timeLabel,
                      style: typography.caption.copyWith(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                        letterSpacing: -0.2,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      periodLabel,
                      style: typography.caption.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: colors.body,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Garis Timeline Vertikal Halus dengan Titik Indikator
            SizedBox(
              width: 18.0,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        width: 1.0,
                        color: (colors.edgeSoft as Color).withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12.0,
                    child: Container(
                      width: 7.0,
                      height: 7.0,
                      decoration: BoxDecoration(
                        color: schedule.system == CalendarSystem.personalPlan
                            ? colors.accent
                            : colors.accentDeep,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 10.0),

            // Kartu Jadwal Clean di Kanan
            Expanded(
              child: _CleanScheduleCard(
                schedule: schedule,
                colors: colors,
                typography: typography,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timeLabel(CalendarDaySchedule s) {
    if (s.system == CalendarSystem.group && s.startTime != null) {
      return s.startTime!;
    }
    return _prayerTime(s.prayerWindow);
  }

  String _periodLabel(BuildContext context, CalendarDaySchedule s) {
    if (s.system == CalendarSystem.group) {
      return s.prayerWindow != null
          ? _prayerWindowLabel(context, s.prayerWindow!, startTime: s.startTime)
          : context.l10n.journeyPortion;
    }
    return _prayerWindowLabel(context, s.prayerWindow, startTime: s.startTime);
  }

  /// Jam sholat adalah tanggung jawab klien (§11.0) — server hanya mengirim
  /// key `prayerWindow`. Sampai ada sumber jam sholat nyata per tanggal, kita
  /// tampilkan label default berikut.
  String _prayerTime(String? prayerWindow) {
    switch (prayerWindow) {
      case 'subuh':
        return '05:00';
      case 'dhuha':
        return '08:00';
      case 'dzuhur':
        return '12:30';
      case 'ashar':
        return '16:00';
      case 'maghrib':
        return '18:15';
      case 'isya':
      case 'night':
        return '19:30';
      default:
        return '--:--';
    }
  }

  String _prayerWindowLabel(
    BuildContext context,
    String? prayerWindow, {
    String? startTime,
  }) {
    final l10n = context.l10n;
    final String name;
    switch (prayerWindow) {
      case 'subuh':
        name = l10n.prayerFajr;
      case 'dhuha':
        name = l10n.journeyPrayerDhuha;
      case 'dzuhur':
        name = l10n.prayerDhuhr;
      case 'ashar':
        name = l10n.prayerAsr;
      case 'maghrib':
        name = l10n.prayerMaghrib;
      case 'isya':
      case 'night':
        name = l10n.prayerIsha;
      default:
        return l10n.journeyTilawah;
    }

    // Dhuha adalah jendela pagi (setelah terbit), tidak memakai awalan qabla/ba'da.
    if (prayerWindow == 'dhuha') return name;

    // Qabla = sebelum waktu sholat, Ba'da = sesudah. Ditentukan dengan
    // membandingkan jam schedule (bila ada) terhadap jam sholat default.
    final prayerMinutes = _prayerMinutes(prayerWindow);
    final scheduleMinutes = _parseMinutes(startTime);
    final isBefore = scheduleMinutes != null && scheduleMinutes < prayerMinutes;
    return isBefore
        ? l10n.journeyBeforePrayer(name)
        : l10n.journeyAfterPrayer(name);
  }

  /// Menit sejak tengah malam untuk jam sholat default per window (§11.0).
  int _prayerMinutes(String? prayerWindow) {
    return switch (prayerWindow) {
      'subuh' => 5 * 60, // 05:00
      'dhuha' => 8 * 60, // 08:00
      'dzuhur' => 12 * 60 + 30, // 12:30
      'ashar' => 16 * 60, // 16:00
      'maghrib' => 18 * 60 + 15, // 18:15
      'isya' || 'night' => 19 * 60 + 30, // 19:30
      _ => 0,
    };
  }

  /// Parsing `"HH:MM"` menjadi menit sejak tengah malam; `null` bila tak bisa.
  int? _parseMinutes(String? hhmm) {
    if (hhmm == null || hhmm.isEmpty) return null;
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }
}

/// Kartu jadwal clean, lapang, dan bernapas bergaya editorial Qurafy.
class _CleanScheduleCard extends StatelessWidget {
  final CalendarDaySchedule schedule;
  final dynamic colors;
  final dynamic typography;

  const _CleanScheduleCard({
    required this.schedule,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    final isPersonal = schedule.system == CalendarSystem.personalPlan;
    final isGroup = schedule.system == CalendarSystem.group;
    final isDone = _isDone(schedule);

    return QfSurfaceCard(
      radius: 16.0,
      padding: EdgeInsets.zero,
      onTap: () => _navigate(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bar aksen kiri — pembeda personal (hijau) vs grup (hijau tua).
          Container(
            width: 3.0,
            color: isPersonal ? colors.accent : colors.accentDeep,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 14.0,
              ),
              child: _buildBody(
                context,
                colors,
                typography,
                isPersonal,
                isGroup,
                isDone,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    dynamic colors,
    dynamic typography,
    bool isPersonal,
    bool isGroup,
    bool isDone,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Baris 1: Judul + ikon checklist (bila selesai)
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                schedule.title.isNotEmpty
                    ? schedule.title
                    : schedule.sourceName,
                style: typography.body.copyWith(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (isDone) ...[
              const SizedBox(width: 8.0),
              Icon(LucideIcons.checkCheck, size: 16.0, color: colors.accent),
            ] else ...[
              const SizedBox(width: 8.0),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isGroup
                        ? context.l10n.journeyOpen
                        : context.l10n.journeyRead,
                    style: typography.caption.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isPersonal ? colors.accent : colors.accentDeep,
                    ),
                  ),
                  const SizedBox(width: 2.0),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 13.0,
                    color: isPersonal ? colors.accent : colors.accentDeep,
                  ),
                ],
              ),
            ],
          ],
        ),

        const SizedBox(height: 5.0),

        // Baris 2: Subjudul ayat + juz
        if (schedule.subtitle.isNotEmpty)
          Row(
            children: [
              Icon(
                LucideIcons.bookOpen,
                size: 12.0,
                color: isPersonal ? colors.accent : colors.muted,
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  schedule.subtitle,
                  style: typography.caption.copyWith(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: colors.body,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

        // Baris Khusus Group: Nama pemegang porsi
        if (isGroup && schedule.member != null) ...[
          const SizedBox(height: 8.0),
          Row(
            children: [
              Icon(LucideIcons.user, size: 12.0, color: colors.muted),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  schedule.member!.name,
                  style: typography.caption.copyWith(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w500,
                    color: colors.muted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: 6.0),

        // Baris Bawah: Badge Personal/Group • Hari ke-N • estimasi durasi
        Row(
          children: [
            _SystemBadge(
              isGroup: isGroup,
              colors: colors,
              typography: typography,
            ),
            if (schedule.dayNumber > 0) ...[
              const SizedBox(width: 8.0),
              Container(
                width: 2.5,
                height: 2.5,
                decoration: BoxDecoration(
                  color: colors.faint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                context.l10n.journeyDayNumber(schedule.dayNumber),
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w600,
                  color: colors.body,
                ),
              ),
            ],
            if (_readingLabel(context, isDone).isNotEmpty) ...[
              const SizedBox(width: 8.0),
              Container(
                width: 2.5,
                height: 2.5,
                decoration: BoxDecoration(
                  color: colors.faint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                _readingLabel(context, isDone),
                maxLines: 1,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  bool _isDone(CalendarDaySchedule s) =>
      s.status == 'done' || s.status == 'completed';

  /// Label durasi pada baris bawah kartu.
  ///
  /// - Selesai & punya durasi aktual → tampilkan hasil ukur (`readingDuration`).
  /// - Belum selesai (atau selesai tanpa durasi) → tampilkan estimasi dengan `±`.
  String _readingLabel(BuildContext context, bool isDone) {
    final actual = schedule.readingDuration;
    if (isDone && actual != null && actual.seconds > 0) {
      if (actual.hours >= 1) {
        final h = actual.hours.toStringAsFixed(1).replaceAll('.0', '');
        return context.l10n.journeyHours(h);
      }
      return context.l10n.journeyMinutes(actual.minutes);
    }
    if (schedule.estimatedReading.isEmpty) return '';
    return '± ${schedule.estimatedReading}';
  }

  void _navigate(BuildContext context) {
    // Navigasi ke home dengan tab yang sesuai (bukan push) supaya tidak
    // menumpuk halaman di atas kalender — ini menghindari error
    // HeroControllerScope/key reservation saat halaman di-push berulang.
    if (schedule.system == CalendarSystem.group) {
      context.go(AppRouter.khatamGroupListPath);
    } else {
      context.go(AppRouter.planPath);
    }
  }
}

/// Badge kecil penanda sistem — "Personal" (hijau) atau "Group" (hijau tua).
class _SystemBadge extends StatelessWidget {
  final bool isGroup;
  final dynamic colors;
  final dynamic typography;

  const _SystemBadge({
    required this.isGroup,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    final color = isGroup ? colors.accentDeep : colors.accent;
    final tint = isGroup ? colors.accentFaint : colors.accentSoft;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.5),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isGroup ? LucideIcons.users : LucideIcons.bookOpen,
            size: 11.0,
            color: color,
          ),
          const SizedBox(width: 4.0),
          Text(
            isGroup
                ? context.l10n.journeySystemGroup
                : context.l10n.journeySystemPersonal,
            style: typography.caption.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Seksi habit hari terpilih — read-only, karena perubahan nilai dilakukan di
/// layar Habit Tracker. Habit tidak pernah `missed` (§11.0), jadi yang
/// ditampilkan hanya tuntas atau berjalan.
class _HabitsSection extends StatefulWidget {
  final List<CalendarHabit> habits;
  final dynamic colors;
  final dynamic typography;
  final ValueChanged<CalendarHabit>? onToggle;
  final Set<String> busyHabitIds;

  const _HabitsSection({
    required this.habits,
    required this.colors,
    required this.typography,
    this.onToggle,
    this.busyHabitIds = const {},
  });

  @override
  State<_HabitsSection> createState() => _HabitsSectionState();
}

class _HabitsSectionState extends State<_HabitsSection> {
  /// Kunci stabil per habit — sama seperti daftar Habit Tracker — supaya state
  /// animasi centang tidak dibuat ulang saat baris dibangun ulang.
  final Map<String, GlobalKey> _rowKeys = {};

  @override
  Widget build(BuildContext context) {
    final habits = widget.habits;
    final colors = widget.colors;
    final typography = widget.typography;
    final doneCount = habits.where((habit) => habit.isDone).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                context.l10n.journeyLegendHabit,
                style: typography.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                  letterSpacing: -0.1,
                ),
              ),
              const Spacer(),
              Text(
                context.l10n.journeyDoneOfTotal(doneCount, habits.length),
                style: typography.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          QfSurfaceCard(
            radius: 16.0,
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 2.0,
            ),
            child: Column(
              children: [
                for (var i = 0; i < habits.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1.0,
                      color: (colors.edgeSoft as Color).withValues(alpha: 0.6),
                    ),
                  _HabitRow(
                    key: _rowKeys.putIfAbsent(habits[i].id, GlobalKey.new),
                    habit: habits[i],
                    colors: colors,
                    typography: typography,
                    onToggle: widget.onToggle,
                    isBusy: widget.busyHabitIds.contains(habits[i].id),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu baris habit: ikon katalog, judul, progres, lalu centang.
///
/// Baris dapat diketuk untuk menandai tuntas / membatalkan. Centang memakai
/// [QfHabitCheckDot] dengan animasi 900ms yang sama dengan Habit Tracker. Slot
/// progres selalu dirender (walau kosong) agar jumlah anak Row tidak berubah
/// antar status; kalau berubah, state animasi centang ikut dibuat ulang dan
/// animasinya hilang. Bentuk pohon widget juga sengaja konstan — `InkWell`
/// selalu ada dan hanya `onTap`-nya yang dimatikan — karena mengganti akar
/// baris membuat state animasi centang dibuang tepat saat animasi mulai. Saat
/// [onToggle] `null` (tanggal masa depan) atau [isBusy] `true` (request masih
/// berjalan), baris dikunci: animasi tetap berjalan, ketukan berikutnya
/// diabaikan.
class _HabitRow extends StatelessWidget {
  final CalendarHabit habit;
  final dynamic colors;
  final dynamic typography;
  final ValueChanged<CalendarHabit>? onToggle;
  final bool isBusy;

  const _HabitRow({
    super.key,
    required this.habit,
    required this.colors,
    required this.typography,
    this.onToggle,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = habit.isDone;
    final canToggle = onToggle != null && !isBusy;

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Container(
            width: 30.0,
            height: 30.0,
            decoration: BoxDecoration(
              color: colors.paper,
              shape: BoxShape.circle,
              border: Border.all(color: colors.edgeSoft, width: 0.8),
            ),
            child: Icon(
              HabitIcon.of(habit.iconKey),
              size: 14.0,
              color: isDone ? colors.accent : colors.muted,
            ),
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Text(
              habit.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.copyWith(
                fontSize: 13.0,
                fontWeight: isDone ? FontWeight.w600 : FontWeight.w500,
                color: isDone ? colors.faint : colors.ink,
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          Text(
            _progressLabel,
            style: typography.caption.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: colors.body,
            ),
          ),
          const SizedBox(width: 8.0),
          SizedBox(
            width: 32.0,
            height: 44.0,
            child: Center(
              child: Opacity(
                opacity: isBusy ? 0.7 : 1.0,
                child: QfHabitCheckDot(
                  key: ValueKey(habit.id),
                  done: isDone,
                  size: 22.0,
                  progress: _progressFraction,
                  animate: true,
                  onPressed: canToggle ? () => onToggle!(habit) : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return InkWell(
      onTap: canToggle ? () => onToggle!(habit) : null,
      borderRadius: BorderRadius.circular(8.0),
      child: row,
    );
  }

  double get _progressFraction {
    final target = habit.target;
    if (habit.mode != 'increment' || target == null || target <= 0) return 0;
    return (habit.value / target).clamp(0.0, 1.0);
  }

  String get _progressLabel {
    final target = habit.target;
    if (habit.mode == 'done') return '';
    if (target != null) return '${habit.value}/$target';
    return '${habit.value}';
  }
}

/// Ringkasan harian — kartu elegan di puncak timeline, merangkum capaian
/// hari terpilih dari `CalendarDay.totals` (§11.3).
class _DailySummaryCard extends StatelessWidget {
  final CalendarDay day;
  final dynamic colors;
  final dynamic typography;

  const _DailySummaryCard({
    required this.day,
    required this.colors,
    required this.typography,
  });

  /// Format durasi: "X jam" bila ≥ 1 jam (1 desimal), selain itu "Y mnt".
  String _formatDuration(BuildContext context, CalendarTotals t) {
    if (t.seconds <= 0) return context.l10n.journeyMinutes(0);
    if (t.hours >= 1) {
      final h = t.hours.toStringAsFixed(1).replaceAll('.0', '');
      return context.l10n.journeyHours(h);
    }
    return context.l10n.journeyMinutes(t.minutes);
  }

  @override
  Widget build(BuildContext context) {
    final totals = day.totals;
    // "Target tercapai" = seluruh bacaan hari itu selesai (tak ada yang
    // tersisa maupun terlewat) — lebih jujur daripada `isTargetMet` server yang
    // hanya menghitung segmen personal (§11.0, BR-GROUP-12).
    final hasTarget =
        day.total > 0 && day.completed == day.total && day.missed == 0;

    return QfSurfaceCard(
      radius: 18.0,
      padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 14.0),
      border: Border.all(color: colors.edgeSoft, width: 0.5),
      shadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 10.0,
          offset: const Offset(0, 3.0),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.015),
          blurRadius: 2.0,
          offset: const Offset(0, 1.0),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: label tenang + tanggal, satu napas.
          Row(
            children: [
              Text(
                context.l10n.journeySummary,
                style: typography.caption.copyWith(
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                  color: colors.faint,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Text(
                DateFormat(
                  'd MMM yyyy',
                  Localizations.localeOf(context).toString(),
                ).format(day.date),
                style: typography.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12.0),

          // Satu baris metrik: durasi • halaman • tuntas — status di kanan.
          Row(
            children: [
              _secondary(_formatDuration(context, totals), colors, typography),
              _dot(colors),
              _secondary(
                context.l10n.journeyPagesRead(totals.pagesRead),
                colors,
                typography,
              ),
              _dot(colors),
              _secondary(
                context.l10n.journeyDoneOfTotal(day.completed, day.total),
                colors,
                typography,
              ),
              const Spacer(),
              _targetStatus(context, hasTarget, colors, typography),
            ],
          ),
        ],
      ),
    );
  }

  /// Teks metrik kecil — tanpa ikon/kotak.
  Widget _secondary(String text, dynamic colors, dynamic typography) {
    return Text(
      text,
      style: typography.caption.copyWith(
        fontSize: 12.0,
        fontWeight: FontWeight.w600,
        color: colors.body,
      ),
    );
  }

  Widget _dot(dynamic colors) => Container(
    width: 3.0,
    height: 3.0,
    margin: const EdgeInsets.symmetric(horizontal: 8.0),
    decoration: BoxDecoration(color: colors.faint, shape: BoxShape.circle),
  );

  /// Status target: ceklis kecil hijau + teks, atau jumlah sisa yang informatif.
  Widget _targetStatus(
    BuildContext context,
    bool hasTarget,
    dynamic colors,
    dynamic typography,
  ) {
    if (hasTarget) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.check, size: 13.0, color: colors.accent),
          const SizedBox(width: 4.0),
          Text(
            context.l10n.journeyReached,
            style: typography.caption.copyWith(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: colors.accent,
            ),
          ),
        ],
      );
    }
    // Belum tuntas: tampilkan apa yang masih kurang — sisa bacaan dan/atau
    // jadwal terlewat, supaya statusnya jelas, bukan sekadar "belum".
    final remaining = day.remaining;
    final missed = day.missed;
    final String text;
    if (missed > 0 && remaining > 0) {
      text = context.l10n.journeyRemainingMissed(remaining, missed);
    } else if (missed > 0) {
      text = context.l10n.journeyMissed(missed);
    } else {
      text = context.l10n.journeyRemaining(remaining);
    }
    return Text(
      text,
      style: typography.caption.copyWith(
        fontSize: 12.0,
        fontWeight: FontWeight.w500,
        color: missed > 0 ? colors.miss : colors.muted,
      ),
    );
  }
}
