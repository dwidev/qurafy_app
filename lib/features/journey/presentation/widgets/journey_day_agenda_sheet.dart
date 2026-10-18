import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import 'journey_dummy_data.dart';

/// Agenda harian Kalender Journey — bottom sheet saat tanggal di-tap.
class JourneyDayAgendaSheet {
  JourneyDayAgendaSheet._();

  static void show(BuildContext context, {required DateTime date}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _JourneyDayAgendaView(date: date),
    );
  }
}

class _JourneyDayAgendaView extends StatelessWidget {
  final DateTime date;

  const _JourneyDayAgendaView({required this.date});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final schedules = JourneyDummyData.schedulesFor(date.day);

    final hasPersonal = schedules.any(
      (s) => s.type == JourneyScheduleType.personal,
    );
    final hasGroup = schedules.any((s) => s.type == JourneyScheduleType.group);
    final hasHabit = schedules.any((s) => s.type == JourneyScheduleType.habit);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20.0),
            ),
          ),
          child: Column(
            children: [
              const SizedBox(height: QurafySpacing.space3),
              // Drag handle
              Container(
                width: 36.0,
                height: 4.0,
                decoration: BoxDecoration(
                  color: colors.edge,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              // Header Sheet
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _dateLabel(date),
                            style: typography.heading.copyWith(
                              fontSize: 18.0,
                              fontWeight: FontWeight.w700,
                              color: colors.ink,
                            ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            schedules.isEmpty
                                ? 'Tidak ada target jadwal'
                                : '${schedules.length} target agenda hari ini',
                            style: typography.caption.copyWith(
                              fontSize: 12.0,
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (schedules.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10.0,
                          vertical: 4.0,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(
                            QurafySpacing.radiusPill,
                          ),
                          border: Border.all(
                            color: colors.accent.withValues(alpha: 0.2),
                            width: 0.6,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5.0,
                              height: 5.0,
                              decoration: BoxDecoration(
                                color: colors.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5.0),
                            Text(
                              'Aktif',
                              style: typography.caption.copyWith(
                                color: colors.accentDeep,
                                fontWeight: FontWeight.w700,
                                fontSize: 11.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              Divider(
                height: 1.0,
                color: colors.edgeSoft.withValues(alpha: 0.7),
              ),
              // Daftar Konten Agenda
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20.0),
                  children: [
                    if (hasPersonal) ...[
                      _SectionHeader(
                        icon: LucideIcons.bookOpen,
                        title: 'Khatam Mandiri',
                        colors: colors,
                        typography: typography,
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      _PersonalCard(
                        label: schedules
                            .firstWhere(
                              (s) => s.type == JourneyScheduleType.personal,
                            )
                            .label,
                        colors: colors,
                        typography: typography,
                        onReadPressed: () {
                          Navigator.of(context).pop();
                          context.push(AppRouter.quranReaderPath);
                        },
                      ),
                      const SizedBox(height: QurafySpacing.space4),
                    ],
                    if (hasGroup) ...[
                      _SectionHeader(
                        icon: LucideIcons.users,
                        title: 'Khatam Bareng',
                        colors: colors,
                        typography: typography,
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      _GroupCard(
                        label: schedules
                            .firstWhere(
                              (s) => s.type == JourneyScheduleType.group,
                            )
                            .label,
                        colors: colors,
                        typography: typography,
                        onOpenPressed: () {
                          Navigator.of(context).pop();
                          context.push(AppRouter.khatamGroupListPath);
                        },
                      ),
                      const SizedBox(height: QurafySpacing.space4),
                    ],
                    if (hasHabit) ...[
                      _SectionHeader(
                        icon: LucideIcons.flame,
                        title: 'Habit & Rutinitas Sunnah',
                        colors: colors,
                        typography: typography,
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      _HabitCard(
                        label: schedules
                            .firstWhere(
                              (s) => s.type == JourneyScheduleType.habit,
                            )
                            .label,
                        colors: colors,
                        typography: typography,
                      ),
                      const SizedBox(height: QurafySpacing.space4),
                    ],
                    _SectionHeader(
                      icon: LucideIcons.clock,
                      title: 'Waktu Sholat',
                      colors: colors,
                      typography: typography,
                    ),
                    const SizedBox(height: QurafySpacing.space2),
                    _PrayerCard(colors: colors, typography: typography),
                    const SizedBox(height: QurafySpacing.space6),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _dateLabel(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final dynamic colors;
  final dynamic typography;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14.0, color: colors.muted),
        const SizedBox(width: QurafySpacing.space2),
        Text(
          title,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontWeight: FontWeight.w600,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}

class _PersonalCard extends StatelessWidget {
  final String label;
  final dynamic colors;
  final dynamic typography;
  final VoidCallback onReadPressed;

  const _PersonalCard({
    required this.label,
    required this.colors,
    required this.typography,
    required this.onReadPressed,
  });

  @override
  Widget build(BuildContext context) {
    return QfSurfaceCard(
      radius: 12.0,
      padding: const EdgeInsets.all(14.0),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36.0,
                height: 36.0,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(
                    color: colors.accent.withValues(alpha: 0.2),
                    width: 0.6,
                  ),
                ),
                child: Icon(
                  LucideIcons.bookOpen,
                  size: 17.0,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.0,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      'Target tilawah personal hari ini',
                      style: typography.caption.copyWith(
                        fontSize: 11.5,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.checkCircle2, size: 18.0, color: colors.accent),
            ],
          ),
          const SizedBox(height: 12.0),
          SizedBox(
            width: double.infinity,
            child: QfButton(
              label: 'Mulai Baca Tilawah',
              icon: LucideIcons.bookOpen,
              onPressed: onReadPressed,
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final String label;
  final dynamic colors;
  final dynamic typography;
  final VoidCallback onOpenPressed;

  const _GroupCard({
    required this.label,
    required this.colors,
    required this.typography,
    required this.onOpenPressed,
  });

  @override
  Widget build(BuildContext context) {
    return QfSurfaceCard(
      radius: 12.0,
      padding: const EdgeInsets.all(14.0),
      child: Row(
        children: [
          Container(
            width: 36.0,
            height: 36.0,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(color: colors.edge, width: 0.6),
            ),
            child: Icon(LucideIcons.users, size: 17.0, color: colors.ink),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.0,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  'Giliran tilawah grup khatam bersama',
                  style: typography.caption.copyWith(
                    fontSize: 11.5,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(LucideIcons.arrowUpRight, size: 18.0, color: colors.ink),
            onPressed: onOpenPressed,
          ),
        ],
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  final String label;
  final dynamic colors;
  final dynamic typography;

  const _HabitCard({
    required this.label,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return QfSurfaceCard(
      radius: 12.0,
      padding: const EdgeInsets.all(14.0),
      child: Row(
        children: [
          Container(
            width: 36.0,
            height: 36.0,
            decoration: BoxDecoration(
              color: colors.paper,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(color: colors.edgeSoft, width: 0.6),
            ),
            child: Icon(LucideIcons.flame, size: 17.0, color: colors.body),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.0,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  'Rutinitas harian untuk dijaga',
                  style: typography.caption.copyWith(
                    fontSize: 11.5,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
          Icon(LucideIcons.circleDashed, size: 18.0, color: colors.faint),
        ],
      ),
    );
  }
}

class _PrayerCard extends StatelessWidget {
  final dynamic colors;
  final dynamic typography;

  const _PrayerCard({required this.colors, required this.typography});

  @override
  Widget build(BuildContext context) {
    const prayers = [
      ('Subuh', '04.41'),
      ('Dzuhur', '11.52'),
      ('Ashar', '15.11'),
      ('Maghrib', '17.56'),
      ('Isya', '19.05'),
    ];

    return QfSurfaceCard(
      radius: 12.0,
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      child: Column(
        children: [
          for (var i = 0; i < prayers.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1.0,
                color: colors.edgeSoft.withValues(alpha: 0.6),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: [
                  Icon(LucideIcons.clock, size: 13.0, color: colors.muted),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Text(
                      prayers[i].$1,
                      style: typography.body.copyWith(
                        fontSize: 13.0,
                        color: colors.body,
                      ),
                    ),
                  ),
                  Text(
                    prayers[i].$2,
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.0,
                      color: colors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
