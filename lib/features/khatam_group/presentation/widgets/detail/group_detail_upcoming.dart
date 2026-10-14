import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';

import '../../../domain/entities/khatam_relay_slot.dart';

import '../group_member_avatar.dart';

/// Satu giliran berikutnya sebagai baris datar di atas kertas, tanpa kartu.
///
/// Berisi nomor urut tenang, avatar pemegang, rentang bacaan sebagai baris
/// utama, dan meta "hari · jam" di bawahnya. Status terjadwal/missed tampil
/// sebagai label tenang di kanan, bukan alarm.
class UpcomingSlotRow extends StatelessWidget {
  final KhatamRelaySlot slot;
  final int index;

  const UpcomingSlotRow({super.key, required this.slot, this.index = 1});

  static const List<String> _months = [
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

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final holder = slot.member;
    final startTime = slot.timeRange.split('–').first.trim();
    final dateLabel =
        'Hari ${slot.dayNumber} · ${slot.date.day} '
        '${_months[slot.date.month - 1]}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nomor urut tenang sebagai penanda posisi pada papan.
          SizedBox(
            width: 18.0,
            child: Padding(
              padding: const EdgeInsets.only(top: 11.0),
              child: Text(
                '$index',
                textAlign: TextAlign.center,
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6.0),
          if (holder != null)
            RelaySlotAvatar(member: holder, size: 38.0)
          else
            PlaceholderAvatar(
              icon: slot.isHidden ? LucideIcons.eyeOff : LucideIcons.userRound,
              size: 38.0,
            ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.verseRange,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3.0),
                Text(
                  slot.isHidden
                      ? 'Pemegang tersembunyi · $dateLabel'
                      : '${slot.holderLabel} · $dateLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Text(
            startTime,
            style: typography.body.copyWith(
              color: colors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 13.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bulatan netral untuk porsi tanpa pemegang tepercaya: ikon saja, tanpa
/// inisial, agar tidak menyiratkan orang tertentu.
class PlaceholderAvatar extends StatelessWidget {
  final IconData icon;
  final double size;

  const PlaceholderAvatar({super.key, required this.icon, this.size = 22.0});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.edgeSoft, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.5, color: colors.faint),
    );
  }
}
