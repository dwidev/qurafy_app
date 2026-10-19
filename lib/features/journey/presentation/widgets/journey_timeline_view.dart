import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/calendar_month.dart';

/// Tampilan timeline harian yang super clean, modern, dan bernapas lega.
///
/// Membaca jadwal dari [CalendarDay] (data asli API), bukan dummy. Setiap
/// schedule jadi satu kartu; kolom kiri menampilkan jam sholat (dari
/// `prayerWindow`) atau jam porsi grup (`startTime`).
class JourneyTimelineView extends StatelessWidget {
  final DateTime selectedDate;
  final CalendarDay day;

  const JourneyTimelineView({
    super.key,
    required this.selectedDate,
    required this.day,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final schedules = day.schedules;

    if (schedules.isEmpty) {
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
                'Tidak Ada Jadwal',
                style: typography.body.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                'Hari tenang tanpa agenda tilawah khusus.',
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
                        'Buka Al-Qur\'an',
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
      itemCount: schedules.length,
      itemBuilder: (context, index) {
        return _TimelineRow(
          schedule: schedules[index],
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
    final periodLabel = _periodLabel(schedule);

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

  String _periodLabel(CalendarDaySchedule s) {
    if (s.system == CalendarSystem.group) {
      return s.prayerWindow != null
          ? _prayerWindowLabel(s.prayerWindow!, startTime: s.startTime)
          : 'Porsi';
    }
    return _prayerWindowLabel(s.prayerWindow, startTime: s.startTime);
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

  String _prayerWindowLabel(String? prayerWindow, {String? startTime}) {
    final String name;
    switch (prayerWindow) {
      case 'subuh':
        name = 'Subuh';
      case 'dhuha':
        name = 'Dhuha';
      case 'dzuhur':
        name = 'Dzuhur';
      case 'ashar':
        name = 'Ashar';
      case 'maghrib':
        name = 'Maghrib';
      case 'isya':
      case 'night':
        name = 'Isya';
      default:
        return 'Tilawah';
    }

    // Dhuha adalah jendela pagi (setelah terbit), tidak memakai awalan qabla/ba'da.
    if (prayerWindow == 'dhuha') return 'Dhuha';

    // Qabla = sebelum waktu sholat, Ba'da = sesudah. Ditentukan dengan
    // membandingkan jam schedule (bila ada) terhadap jam sholat default.
    final prayerMinutes = _prayerMinutes(prayerWindow);
    final scheduleMinutes = _parseMinutes(startTime);
    final isBefore = scheduleMinutes != null && scheduleMinutes < prayerMinutes;
    final prefix = isBefore ? 'Qabla' : "Ba'da";
    return '$prefix $name';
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
                    isGroup ? 'Buka' : 'Baca',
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
                'Hari ke-${schedule.dayNumber}',
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w600,
                  color: colors.body,
                ),
              ),
            ],
            if (schedule.estimatedReading.isNotEmpty) ...[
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
                schedule.estimatedReading,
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
            isGroup ? 'Group' : 'Personal',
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
