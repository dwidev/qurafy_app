import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import 'journey_dummy_data.dart';

/// Tampilan timeline harian yang super clean, modern, dan bernapas lega.
/// Mengikuti prinsip design system Qurafy: White–Black–Green, minimalis dan tenang.
class JourneyTimelineView extends StatelessWidget {
  final DateTime selectedDate;
  final List<JourneyDayScheduleItem> schedules;

  const JourneyTimelineView({
    super.key,
    required this.selectedDate,
    required this.schedules,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
                onTap: () => context.push(AppRouter.quranReaderPath),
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

    // Timeline dengan penanda waktu sholat di kiri & kartu tilawah di kanan
    final slots = [
      _TimelineSlot(
        timeLabel: '05:00',
        periodLabel: 'Subuh',
        item: schedules
            .where((s) => s.type == JourneyScheduleType.personal)
            .firstOrNull,
      ),
      _TimelineSlot(timeLabel: '08:00', periodLabel: 'Dhuha', item: null),
      _TimelineSlot(
        timeLabel: '12:30',
        periodLabel: 'Dzuhur',
        item: schedules
            .where((s) => s.type == JourneyScheduleType.group)
            .firstOrNull,
      ),
      _TimelineSlot(timeLabel: '16:00', periodLabel: 'Ashar', item: null),
      _TimelineSlot(
        timeLabel: '18:15',
        periodLabel: 'Maghrib',
        item: schedules
            .where((s) => s.type == JourneyScheduleType.habit)
            .firstOrNull,
      ),
      _TimelineSlot(timeLabel: '19:30', periodLabel: 'Isya', item: null),
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 32.0),
      itemCount: slots.length,
      itemBuilder: (context, index) {
        return _TimelineRow(
          slot: slots[index],
          colors: colors,
          typography: typography,
        );
      },
    );
  }
}

class _TimelineSlot {
  final String timeLabel;
  final String periodLabel;
  final JourneyDayScheduleItem? item;

  const _TimelineSlot({
    required this.timeLabel,
    required this.periodLabel,
    this.item,
  });
}

class _TimelineRow extends StatelessWidget {
  final _TimelineSlot slot;
  final dynamic colors;
  final dynamic typography;

  const _TimelineRow({
    required this.slot,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    final hasItem = slot.item != null;

    return Padding(
      padding: EdgeInsets.only(bottom: hasItem ? 12.0 : 6.0),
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
                      slot.timeLabel,
                      style: typography.caption.copyWith(
                        fontSize: 12.0,
                        fontWeight: hasItem ? FontWeight.w700 : FontWeight.w500,
                        color: hasItem ? colors.ink : colors.muted,
                        letterSpacing: -0.2,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      slot.periodLabel,
                      style: typography.caption.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: hasItem ? colors.body : colors.faint,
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
                  // Garis vertikal tipis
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
                  // Titik dot timeline
                  Positioned(
                    top: 12.0,
                    child: Container(
                      width: hasItem ? 7.0 : 5.0,
                      height: hasItem ? 7.0 : 5.0,
                      decoration: BoxDecoration(
                        color: hasItem ? colors.accent : colors.edge,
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
              child: hasItem
                  ? _CleanScheduleCard(
                      item: slot.item!,
                      colors: colors,
                      typography: typography,
                    )
                  : const SizedBox(height: 28.0),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu jadwal clean, lapang, dan bernapas bergaya editorial Qurafy.
/// Menghilangkan tumpukan kotak berlebih (box-in-a-box) agar terasa rileks dan modern.
class _CleanScheduleCard extends StatelessWidget {
  final JourneyDayScheduleItem item;
  final dynamic colors;
  final dynamic typography;

  const _CleanScheduleCard({
    required this.item,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    final isPersonal = item.type == JourneyScheduleType.personal;
    final isGroup = item.type == JourneyScheduleType.group;

    return QfSurfaceCard(
      radius: 16.0,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      onTap: () {
        if (isGroup) {
          context.push(AppRouter.khatamGroupListPath);
        } else {
          context.push(AppRouter.quranReaderPath);
        }
      },
      border: Border.all(
        color: isPersonal
            ? (colors.accent as Color).withValues(alpha: 0.22)
            : colors.edgeSoft,
        width: 1.0,
      ),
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
          // Baris 1: Judul Rencana & Aksi Cepat di Kanan
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  item.label,
                  style: typography.body.copyWith(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: colors.ink,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8.0),
              if (item.isCompleted)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.checkCheck,
                      size: 13.0,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 4.0),
                    Text(
                      'Selesai',
                      style: typography.caption.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isGroup ? 'Buka' : 'Baca',
                      style: typography.caption.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isPersonal ? colors.accent : colors.ink,
                      ),
                    ),
                    const SizedBox(width: 2.0),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 13.0,
                      color: isPersonal ? colors.accent : colors.ink,
                    ),
                  ],
                ),
            ],
          ),

          const SizedBox(height: 5.0),

          // Baris 2: Target Ayat & Informasi Juz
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
                  '${item.surahAyahRange} • ${item.juzLabel}',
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

          // Baris Khusus Group: Avatar Stack Anggota
          if (isGroup && item.members.isNotEmpty) ...[
            const SizedBox(height: 8.0),
            Row(
              children: [
                _GroupStyleAvatarStack(
                  members: item.members,
                  colors: colors,
                  typography: typography,
                  size: 22.0,
                ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text(
                    '${item.totalMembers} Anggota • ${item.progressText}',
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

          // Baris Bawah: Kategori (Sentence-case) • Porsi • Estimasi Durasi
          Row(
            children: [
              // Aksen dot kecil sesuai kategori
              Container(
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  color: isPersonal
                      ? colors.accent
                      : (isGroup ? colors.ink : colors.muted),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5.0),
              Text(
                item.category,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                ),
              ),
              const SizedBox(width: 6.0),
              Container(
                width: 2.5,
                height: 2.5,
                decoration: BoxDecoration(
                  color: colors.faint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6.0),
              Flexible(
                child: Text(
                  item.portionLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w500,
                    color: colors.muted,
                  ),
                ),
              ),
              if (item.estimatedDuration.isNotEmpty) ...[
                const SizedBox(width: 6.0),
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
                  item.estimatedDuration,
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
      ),
    );
  }
}

/// Avatar stack anggota identik dengan [GroupMemberAvatar] & [_AvatarStack] di grup.
class _GroupStyleAvatarStack extends StatelessWidget {
  final List<String> members;
  final dynamic colors;
  final dynamic typography;
  final double size;

  const _GroupStyleAvatarStack({
    required this.members,
    required this.colors,
    required this.typography,
    this.size = 24.0,
  });

  @override
  Widget build(BuildContext context) {
    final visible = members.take(4).toList();
    const step = 15.0;
    final width = visible.isEmpty ? 0.0 : step * (visible.length - 1) + size;

    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < visible.length; i++)
            Positioned(
              left: i * step,
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Lingkaran avatar monokrom netral (edgeSoft + ink) persis GroupMemberAvatar
                    Container(
                      width: size,
                      height: size,
                      alignment: Alignment.center,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        visible[i].substring(0, 1).toUpperCase(),
                        style: typography.label.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: size * 0.38,
                          letterSpacing: 0.2,
                          height: 1.0,
                        ),
                      ),
                    ),
                    // Ring border putih pemisah antar avatar
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.surface, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
