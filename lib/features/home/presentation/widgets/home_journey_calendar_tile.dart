import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

import 'home_card.dart';

/// Pintasan menuju halaman Kalender Journey.
///
/// Bergaya [HomeCard] terang (permukaan standar), selaras dengan kartu Home
/// lain — bukan gradasi gelap seperti [HomeAnalyticsTile], supaya dua pintasan
/// itu tidak saling menyaingi secara visual.
class HomeJourneyCalendarTile extends StatelessWidget {
  final VoidCallback? onTap;

  const HomeJourneyCalendarTile({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return HomeCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              LucideIcons.calendarDays,
              size: 16,
              color: colors.accent,
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kalender Journey',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 13.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  'Jadwal, giliran grup & sholat dalam satu kalender',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
        ],
      ),
    );
  }
}
