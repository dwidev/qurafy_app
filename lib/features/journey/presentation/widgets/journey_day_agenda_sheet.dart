import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import 'journey_dummy_data.dart';

/// Agenda harian Kalender Journey — bottom sheet saat tanggal diketuk.
///
/// Desain clean, modern, dan bernuansa editorial mushaf:
/// - Latar paper murni tanpa kontras hitam yang menabrak.
/// - Tipografi tanggal yang lapang dan tenang.
/// - Kartu tilawah berhierarki jernih dengan border halus dan bayangan mikro.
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

    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final isPast = date.isBefore(DateTime(now.year, now.month, now.day));

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 20.0,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12.0),
            // Handle bar minimalis
            Center(
              child: Container(
                width: 36.0,
                height: 4.0,
                decoration: BoxDecoration(
                  color: colors.edge,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ),
            const SizedBox(height: 20.0),

            // Header: Nama Hari & Penanggalan
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    _dayName(date.weekday),
                    style: typography.heading.copyWith(
                      fontSize: 22.0,
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                      letterSpacing: -0.5,
                    ),
                  ),
                  if (isToday) ...[
                    const SizedBox(width: 8.0),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusPill,
                        ),
                      ),
                      child: Text(
                        'Hari Ini',
                        style: typography.caption.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: colors.accentDeep,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 3.0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Text(
                '${date.day} ${_monthName(date.month)} ${date.year} • ${_hijriSubtitle(date)}',
                style: typography.caption.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                ),
              ),
            ),

            const SizedBox(height: 16.0),
            Divider(height: 1.0, color: colors.edgeSoft),
            const SizedBox(height: 16.0),

            // Konten Jadwal
            if (schedules.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 28.0,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44.0,
                        height: 44.0,
                        decoration: BoxDecoration(
                          color: colors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.edgeSoft,
                            width: 1.0,
                          ),
                        ),
                        child: Icon(
                          LucideIcons.calendarCheck2,
                          size: 20.0,
                          color: colors.muted,
                        ),
                      ),
                      const SizedBox(height: 12.0),
                      Text(
                        'Tidak Ada Target Terjadwal',
                        style: typography.body.copyWith(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        'Hari bebas untuk tilawah mandiri tanpa batas target.',
                        textAlign: TextAlign.center,
                        style: typography.caption.copyWith(
                          fontSize: 12.0,
                          color: colors.muted,
                        ),
                      ),
                      const SizedBox(height: 16.0),
                      QfButton(
                        label: 'Buka Mushaf Bebas',
                        icon: LucideIcons.bookOpen,
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.push(AppRouter.quranReaderPath);
                        },
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    for (final item in schedules) ...[
                      _TilawahAgendaCard(
                        item: item,
                        isPast: isPast,
                        colors: colors,
                        typography: typography,
                        onTap: () {
                          Navigator.of(context).pop();
                          if (item.type == JourneyScheduleType.group) {
                            context.push(AppRouter.khatamGroupListPath);
                          } else {
                            context.push(AppRouter.quranReaderPath);
                          }
                        },
                      ),
                      const SizedBox(height: 12.0),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 4.0),
          ],
        ),
      ),
    );
  }

  static String _dayName(int weekday) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    return days[weekday - 1];
  }

  static String _monthName(int month) {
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
    return months[month - 1];
  }

  static String _hijriSubtitle(DateTime date) {
    const hijriMonths = [
      'Muharram',
      'Safar',
      'Rabi\'ul Awwal',
      'Rabi\'ul Akhir',
      'Jumadil Ula',
      'Jumadil Akhir',
      'Rajab',
      'Sya\'ban',
      'Ramadhan',
      'Syawwal',
      'Dzulqa\'dah',
      'Dzulhijjah',
    ];
    final hijriName = hijriMonths[(date.month + 2) % 12];
    return '${date.day} $hijriName 1448 H';
  }
}

/// Kartu agenda tilawah individual bergaya editorial modern.
class _TilawahAgendaCard extends StatelessWidget {
  final JourneyDayScheduleItem item;
  final bool isPast;
  final dynamic colors;
  final dynamic typography;
  final VoidCallback onTap;

  const _TilawahAgendaCard({
    required this.item,
    required this.isPast,
    required this.colors,
    required this.typography,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (
      Color dotColor,
      String categoryLabel,
      String subtitle,
      String actionLabel,
      IconData actionIcon,
    ) = switch (item.type) {
      JourneyScheduleType.personal => (
        colors.accent as Color,
        'Khatam Mandiri',
        'Target tilawah terstruktur • ±12 menit',
        isPast ? 'Lihat Tilawah' : 'Mulai Tilawah',
        LucideIcons.bookOpen,
      ),
      JourneyScheduleType.group => (
        colors.ink as Color,
        'Khatam Bareng',
        'Giliran tilawah kelompok bersama',
        'Buka Grup',
        LucideIcons.arrowUpRight,
      ),
      JourneyScheduleType.habit => (
        colors.muted as Color,
        'Rutinitas Harian',
        'Sunnah membaca ayat pilihan',
        'Baca',
        LucideIcons.bookOpen,
      ),
    };

    final isPersonal = item.type == JourneyScheduleType.personal;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: isPersonal
              ? (colors.accent as Color).withValues(alpha: 0.28)
              : (colors.edgeSoft as Color),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: (colors.ink as Color).withValues(alpha: 0.025),
            offset: const Offset(0, 1.5),
            blurRadius: 3.0,
          ),
        ],
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris 1: Kategori + Status Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6.0,
                    height: 6.0,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Text(
                    categoryLabel,
                    style: typography.caption.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isPersonal ? colors.accentDeep : colors.muted,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
              if (isPast && isPersonal)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7.0,
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.check, size: 11.0, color: colors.accent),
                      const SizedBox(width: 3.0),
                      Text(
                        'Selesai',
                        style: typography.caption.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: colors.accentDeep,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8.0),

          // Baris 2: Target Tilawah Utama
          Text(
            item.label,
            style: typography.heading.copyWith(
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              color: colors.ink,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 2.0),

          // Baris 3: Subjudul Keterangan
          Text(
            subtitle,
            style: typography.caption.copyWith(
              fontSize: 12.0,
              color: colors.muted,
            ),
          ),

          const SizedBox(height: 14.0),

          // Baris 4: Tombol Aksi
          SizedBox(
            width: double.infinity,
            child: isPersonal
                ? QfButton(
                    label: actionLabel,
                    icon: actionIcon,
                    onPressed: onTap,
                  )
                : OutlinedButton.icon(
                    onPressed: onTap,
                    icon: Icon(actionIcon, size: 15.0, color: colors.ink),
                    label: Text(
                      actionLabel,
                      style: typography.caption.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10.0),
                      side: BorderSide(color: colors.edge, width: 1.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
