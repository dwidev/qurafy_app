import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/widgets/cards/qf_hero_banner.dart';
import 'package:qurafy_app/core/widgets/qf_stat_grid.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final statItems = [
      QfStatItem(icon: LucideIcons.calendar, label: 'Hari Ke', value: '3 / 30'),
      QfStatItem(icon: LucideIcons.flame, label: 'Streak', value: '5 Hari'),
      QfStatItem(icon: LucideIcons.book, label: 'Sisa Hal', value: '270 Hal'),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header (Location & Next Prayer)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.mapPin, size: 16, color: colors.muted),
                  const SizedBox(width: 4),
                  Text(
                    'Jakarta, ID',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? colors.edgeSoft : const Color(0xFFF2F2F2),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.sunset, size: 12, color: colors.accent),
                    const SizedBox(width: 4),
                    Text(
                      'Maghrib 18:05',
                      style: typography.caption.copyWith(
                        color: colors.body,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),

          // 2. Prayer Times horizontal strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildPrayerTimeTile(
                  context,
                  'Subuh',
                  '04:45',
                  false,
                  colors,
                  typography,
                  isDark,
                ),
                _buildPrayerTimeTile(
                  context,
                  'Dzuhur',
                  '12:00',
                  false,
                  colors,
                  typography,
                  isDark,
                ),
                _buildPrayerTimeTile(
                  context,
                  'Ashar',
                  '15:15',
                  false,
                  colors,
                  typography,
                  isDark,
                ),
                _buildPrayerTimeTile(
                  context,
                  'Maghrib',
                  '18:05',
                  true,
                  colors,
                  typography,
                  isDark,
                ),
                _buildPrayerTimeTile(
                  context,
                  'Isya',
                  '19:15',
                  false,
                  colors,
                  typography,
                  isDark,
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // 3. Greeting
          Text(
            'Assalamu\'alaikum,',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Fahmi',
            style: typography.fontVoice.copyWith(
              color: colors.ink,
              fontSize: 28,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // 4. Inspirasi Hari Ini Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.edgeSoft, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INSPIRASI HARI INI',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Container(
                  width: double.infinity,
                  alignment: Alignment.centerRight,
                  child: Text(
                    'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                    style: typography.arabic.copyWith(
                      fontSize: 22,
                      color: colors.ink,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  '"Ingatlah, hanya dengan mengingati Allah-lah hati menjadi tenteram."',
                  style: typography.body.copyWith(
                    color: colors.body,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  'Ar-Ra\'d: 28',
                  style: typography.caption.copyWith(color: colors.faint),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // 5. Fokus Hari Ini Card (Light Green theme)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.accent.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FOKUS HARI INI',
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tadabbur Hari Ini',
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Target bacaan hari ini adalah Halaman 21 - 30. Ambil jeda 10 menit untuk terhubung dengan Al-Qur\'an.',
                  style: typography.body.copyWith(
                    color: colors.body,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                ElevatedButton(
                  onPressed: () => context.push(AppRouter.readerPath),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lanjutkan',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        LucideIcons.arrowRight,
                        size: 16,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // 6. Grid 2x2 Stat Tiles (Using QfStatGrid)
          QfStatGrid(stats: statItems),
          const SizedBox(height: QurafySpacing.space4),

          // 7. Rencana Aktif Card (Using QfHeroBanner per custom spec)
          QfHeroBanner(
            categoryLabel: 'Khatam Planner',
            title: 'Ramadan Challenge',
            description: 'Target menyelesaikan 30 juz dalam 30 hari.',
            actionLabel: 'Detail Rencana',
            onActionPressed: () => context.go(AppRouter.planPath),
          ),
          const SizedBox(height: QurafySpacing.space3),
        ],
      ),
    );
  }

  Widget _buildPrayerTimeTile(
    BuildContext context,
    String label,
    String time,
    bool isActive,
    QurafyColors colors,
    QurafyTypography typography,
    bool isDark,
  ) {
    final bg = isActive
        ? (isDark ? Colors.white : Colors.black)
        : colors.surface;
    final textColor = isActive
        ? (isDark ? Colors.black : Colors.white)
        : colors.body;
    final subtitleColor = isActive
        ? (isDark ? Colors.black54 : Colors.white.withValues(alpha: 0.7))
        : colors.muted;
    final border = isActive
        ? BorderSide.none
        : BorderSide(color: colors.edgeSoft, width: 1);

    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: border != BorderSide.none
            ? Border.fromBorderSide(border)
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: typography.caption.copyWith(
              color: subtitleColor,
              fontWeight: FontWeight.w500,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            time,
            style: typography.body.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
