import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/features/khatam/presentation/widgets/plan_timeline_list.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class KhatamPlanPage extends StatefulWidget {
  const KhatamPlanPage({super.key});

  @override
  State<KhatamPlanPage> createState() => _KhatamPlanPageState();
}

class _KhatamPlanPageState extends State<KhatamPlanPage> {
  int _plannerTabIndex = 0; // 0 = Terbaru & Mendatang, 1 = Perjalanan Penuh

  final List<TimelineItem> _timelineItems = [
    const TimelineItem(
      dayNumber: 1,
      range: 'Halaman 1 - 10',
      date: '27 Agt',
      status: TimelineItemStatus.completed,
    ),
    const TimelineItem(
      dayNumber: 2,
      range: 'Halaman 11 - 20',
      date: '28 Agt',
      status: TimelineItemStatus.completed,
    ),
    const TimelineItem(
      dayNumber: 3,
      range: 'Halaman 21 - 30',
      date: 'Today',
      status: TimelineItemStatus.inProgress,
    ),
    const TimelineItem(
      dayNumber: 4,
      range: 'Halaman 31 - 40',
      date: 'Tomorrow',
      status: TimelineItemStatus.pending,
    ),
    const TimelineItem(
      dayNumber: 5,
      range: 'Halaman 41 - 50',
      date: '31 Agt',
      status: TimelineItemStatus.missed,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return Column(
      children: [
        // 1. Header simple (no back button per request)
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: QurafySpacing.space4,
          ),
          child: Row(
            children: [
              Text(
                'Khatam Planner',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 2. Hero card gradient diagonal
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(QurafySpacing.space4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.accent.withValues(alpha: isDark ? 0.25 : 0.15),
                        isDark ? const Color(0xFF171717) : Colors.white,
                      ],
                    ),
                    border: Border.all(color: colors.edgeSoft, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          'KHATAM PLANNER',
                          style: typography.caption.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            fontSize: 9,
                          ),
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colors.edgeSoft,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              LucideIcons.bookOpen,
                              color: colors.accent,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: QurafySpacing.space3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ramadan Challenge',
                                  style: typography.fontVoice.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: colors.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Menyelesaikan 30 juz dalam 30 hari.',
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      OutlinedButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Membuka Pengaturan Plan...'),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.ink,
                          side: BorderSide(color: colors.edge),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        child: Text(
                          'Pengaturan Plan',
                          style: typography.caption.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),

                // 3. Card Progress
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(QurafySpacing.space4),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(20),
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
                        'PROGRESS',
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Hari 3 / 30',
                            style: typography.heading.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                            ),
                          ),
                          Text(
                            '27 hari tersisa',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: LinearProgressIndicator(
                          value: 0.10,
                          color: colors.accent,
                          backgroundColor: colors.edgeSoft,
                          minHeight: 4,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      const Divider(),
                      const SizedBox(height: QurafySpacing.space2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildProgressGridItem(
                            'Hari Ini',
                            'Sedang Berjalan',
                            colors,
                            typography,
                          ),
                          _buildProgressGridItem(
                            'Tersisa',
                            '270 Halaman',
                            colors,
                            typography,
                          ),
                          _buildProgressGridItem(
                            'Selesai Pada',
                            '28 Sep',
                            colors,
                            typography,
                          ),
                          _buildProgressGridItem(
                            'Streak',
                            '5 Hari',
                            colors,
                            typography,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),

                // 4. Spotlight Card "Hari Ini" (Solid Black)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(QurafySpacing.space4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F0F0F) : Colors.black,
                    borderRadius: BorderRadius.circular(20),
                    border: isDark
                        ? Border.all(color: colors.edge, width: 1)
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'HARI INI',
                            style: TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: const Text(
                              'Pending',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      const Text(
                        'Halaman 21 - 30 (Juz 2)',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Al-Baqarah 2:202 → Ali \'Imran 3:123',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: const [
                          Icon(
                            LucideIcons.clock,
                            color: Colors.white54,
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Estimasi 15 Menit',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () => context.push(AppRouter.readerPath),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                LucideIcons.play,
                                color: Colors.black,
                                size: 18,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Lanjutkan',
                                style: TextStyle(
                                  color: Colors.black,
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
                const SizedBox(height: QurafySpacing.space4),

                // 5. Card Konsistensi Heatmap
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(QurafySpacing.space4),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.edgeSoft, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KONSISTENSI',
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Laporan Harian',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: List.generate(30, (index) {
                          Color boxColor = colors.edgeSoft;
                          Border? border;

                          if (index < 2) {
                            boxColor = colors.accentSoft; // Completed
                          } else if (index == 2) {
                            boxColor = colors.edgeSoft; // Today pending
                            border = Border.all(color: colors.ink, width: 2.0);
                          } else if (index == 4) {
                            boxColor =
                                colors.edge; // Missed (Netral Muted grey)
                          }

                          return Container(
                            width: 22.0,
                            height: 22.0,
                            decoration: BoxDecoration(
                              color: boxColor,
                              borderRadius: BorderRadius.circular(6),
                              border: border,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: QurafySpacing.space4),
                      Row(
                        children: [
                          _buildLegendDot(
                            colors.accentSoft,
                            'Selesai',
                            colors,
                            typography,
                          ),
                          const SizedBox(width: 12),
                          _buildLegendDot(
                            colors.edge,
                            'Terlewat',
                            colors,
                            typography,
                          ),
                          const SizedBox(width: 12),
                          _buildLegendDot(
                            colors.edgeSoft,
                            'Mendatang',
                            colors,
                            typography,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),

                // 6. Tab Switcher
                Row(
                  children: [
                    _buildTabSwitcherItem(
                      'Terbaru & Mendatang',
                      _plannerTabIndex == 0,
                      () {
                        setState(() => _plannerTabIndex = 0);
                      },
                      colors,
                      typography,
                    ),
                    const SizedBox(width: 16),
                    _buildTabSwitcherItem(
                      'Perjalanan Penuh',
                      _plannerTabIndex == 1,
                      () {
                        setState(() => _plannerTabIndex = 1);
                      },
                      colors,
                      typography,
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),

                // 7. List item jadwal
                Column(
                  children: List.generate(
                    _plannerTabIndex == 0 ? 3 : _timelineItems.length,
                    (index) {
                      final item = _timelineItems[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.edgeSoft, width: 1),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: colors.edgeSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  '${item.dayNumber}',
                                  style: typography.body.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colors.body,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.range,
                                    style: typography.body.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colors.ink,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '10 ayat · ${item.date}',
                                    style: typography.caption.copyWith(
                                      color: colors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressGridItem(
    String label,
    String value,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendDot(
    Color color,
    String label,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: typography.caption.copyWith(color: colors.muted, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildTabSwitcherItem(
    String label,
    bool isActive,
    VoidCallback onTap,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: typography.body.copyWith(
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              color: isActive ? colors.ink : colors.faint,
              fontSize: 14,
            ),
          ),
          if (isActive)
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 28,
              height: 2,
              color: colors.ink,
            ),
        ],
      ),
    );
  }
}
