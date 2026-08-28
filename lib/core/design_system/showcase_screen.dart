import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';

// Components & Primitives
import 'package:qurafy_app/core/components/hero_banner.dart';
import 'package:qurafy_app/core/components/stat_tile.dart';
import 'package:qurafy_app/core/components/consistency_heatmap.dart';
import 'package:qurafy_app/core/components/verse_card.dart';
import 'package:qurafy_app/core/components/today_schedule_card.dart';
import 'package:qurafy_app/core/components/plan_timeline_list.dart';
import 'package:qurafy_app/core/components/schedule_boundary_lock.dart';
import 'package:qurafy_app/core/components/regenerate_confirm_sheet.dart';
import 'package:qurafy_app/core/components/settings_tile.dart';

class ShowcaseScreen extends StatelessWidget {
  final ValueChanged<ThemeMode> onSetThemeMode;
  final ThemeMode themeMode;

  const ShowcaseScreen({
    super.key,
    required this.onSetThemeMode,
    required this.themeMode,
  });

  void _showRegenerateSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return RegenerateConfirmSheet(
          onConfirm: () {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Rencana khatam berhasil diubah.')),
            );
          },
          onCancel: () => Navigator.pop(context),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    final timelineItems = [
      const TimelineItem(dayNumber: 1, range: 'Hal. 1 - 10', date: '28 Agt', status: TimelineItemStatus.completed),
      const TimelineItem(dayNumber: 2, range: 'Hal. 11 - 20', date: 'Yesterday', status: TimelineItemStatus.completed),
      const TimelineItem(dayNumber: 3, range: 'Hal. 21 - 30', date: 'Today', status: TimelineItemStatus.inProgress),
      const TimelineItem(dayNumber: 4, range: 'Hal. 31 - 40', date: 'Tomorrow', status: TimelineItemStatus.pending),
      const TimelineItem(dayNumber: 5, range: 'Hal. 41 - 50', date: '31 Agt', status: TimelineItemStatus.missed),
    ];

    final statItems = [
      const QurafyStatItem(
        icon: Icons.calendar_today_outlined,
        label: 'Hari Ke',
        value: '3 / 30',
      ),
      const QurafyStatItem(
        icon: Icons.local_fire_department_outlined,
        label: 'Streak',
        value: '5 Hari',
      ),
      const QurafyStatItem(
        icon: Icons.menu_book_outlined,
        label: 'Sisa Hal',
        value: '270 Hal',
      ),
    ];

    final heatmapDays = [
      const HeatmapDay(status: HeatmapDayStatus.done, isToday: false),
      const HeatmapDay(status: HeatmapDayStatus.done, isToday: false),
      const HeatmapDay(status: HeatmapDayStatus.missed, isToday: false),
      const HeatmapDay(status: HeatmapDayStatus.done, isToday: false),
      const HeatmapDay(status: HeatmapDayStatus.done, isToday: true), // Hari ini
      const HeatmapDay(status: HeatmapDayStatus.upcoming, isToday: false),
      const HeatmapDay(status: HeatmapDayStatus.upcoming, isToday: false),
      const HeatmapDay(status: HeatmapDayStatus.upcoming, isToday: false),
      const HeatmapDay(status: HeatmapDayStatus.upcoming, isToday: false),
      const HeatmapDay(status: HeatmapDayStatus.upcoming, isToday: false),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Qurafy Components Showcase', style: typography.heading.copyWith(color: colors.ink)),
        backgroundColor: colors.surface,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(color: colors.edgeSoft, width: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: QurafySpacing.all4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 7.7: Hero Banner
            QurafyHeroBanner(
              categoryLabel: 'Khatam Planner',
              title: 'Rencana Ramadhan',
              description: 'Target menyelesaikan 30 juz dalam 30 hari.',
              actionLabel: 'Ubah Jadwal',
              onActionPressed: () => _showRegenerateSheet(context),
            ),
            const SizedBox(height: QurafySpacing.space4),

            // Section 7.8: Stat Grid
            Text('1. Stat Grid (Section 7.8)', style: typography.label.copyWith(color: colors.muted)),
            const SizedBox(height: QurafySpacing.space2),
            QurafyStatGrid(
              stats: statItems,
              bottomInfoLabel: '5 hari konsisten membaca berturut-turut',
            ),
            const SizedBox(height: QurafySpacing.space4),

            // Section 7.9: Consistency Heatmap
            Text('2. Consistency Heatmap (Section 7.9)', style: typography.label.copyWith(color: colors.muted)),
            const SizedBox(height: QurafySpacing.space2),
            QurafyConsistencyHeatmap(days: heatmapDays),
            const SizedBox(height: QurafySpacing.space4),

            // TodayScheduleCard Showcase (Elevated Cards)
            Text('3. TodayScheduleCard (Elevated Card - Section 7.2 & 8.1)', style: typography.label.copyWith(color: colors.muted)),
            const SizedBox(height: QurafySpacing.space2),
            TodayScheduleCard(
              dayNumber: 3,
              totalDays: 30,
              pagesRange: 'Hal. 21 - 30',
              progress: 0.4,
              isCompleted: false,
              onContinue: () {},
            ),
            const SizedBox(height: QurafySpacing.space4),

            // VerseCard & ScheduleBoundaryLock Showcase (Flat Cards)
            Text('4. VerseCard (Flat Card - Section 7.2 & 8.2)', style: typography.label.copyWith(color: colors.muted)),
            const SizedBox(height: QurafySpacing.space2),
            const VerseCard(
              verseNumber: '٣٢',
              arabicText: 'إِنَّا نَحْنُ نَزَّلْنَا الذِّكْرَ وَإِنَّا لَهُ لَحَافِظُونَ',
              translation: 'Sesungguhnya Kamilah yang menurunkan Al-Qur\'an, dan pasti Kami (pula) yang memeliharanya.',
            ),
            const VerseCard(
              verseNumber: '٣٣',
              arabicText: 'وَمَا أَرْسَلْنَا قَبْلَكَ إِلَّا رِجَالًا نُوحِي إِلَيْهِمْ',
              translation: 'Dan Kami tidak mengutus sebelum engkau (Muhammad), melainkan orang-orang laki-laki yang Kami beri wahyu kepada mereka.',
              showBottomBorder: false, // hilang di item terakhir (Section 7.2)
            ),
            const SizedBox(height: QurafySpacing.space4),

            Text('5. ScheduleBoundaryLock (Batas Besok)', style: typography.label.copyWith(color: colors.muted)),
            const SizedBox(height: QurafySpacing.space2),
            const ScheduleBoundaryLock(
              isLocked: true,
              child: VerseCard(
                verseNumber: '٣٤',
                arabicText: 'فَسْـَٔلُوٓا۟ أَهْلَ ٱلذِّكْرِ إِن كُنتُمْ لَا تَعْلَمُونَ',
                translation: 'Maka tanyakanlah kepada orang yang mempunyai pengetahuan jika kamu tidak mengetahui.',
                isInteractive: false,
                showBottomBorder: false,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),

            // PlanTimelineList Showcase (Flat Timeline)
            Text('6. PlanTimelineList (Flat List)', style: typography.label.copyWith(color: colors.muted)),
            const SizedBox(height: QurafySpacing.space2),
            PlanTimelineList(items: timelineItems),
            const SizedBox(height: QurafySpacing.space4),

            // SettingsTiles Showcase
            Text('7. Settings & Swatch Preview', style: typography.label.copyWith(color: colors.muted)),
            const SizedBox(height: QurafySpacing.space2),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: Column(
                children: [
                  SettingsTile(
                    title: 'Pilih Tema',
                    subtitle: 'Ganti tema aplikasi',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ThemeSwatch(
                          paperColor: const Color(0xFFFFFFFF),
                          accentColor: const Color(0xFF16A34A),
                          isSelected: themeMode == ThemeMode.light,
                          onTap: () => onSetThemeMode(ThemeMode.light),
                        ),
                        const SizedBox(width: QurafySpacing.space2),
                        ThemeSwatch(
                          paperColor: const Color(0xFF0A0A0A),
                          accentColor: const Color(0xFF4ADE80),
                          isSelected: themeMode == ThemeMode.dark,
                          onTap: () => onSetThemeMode(ThemeMode.dark),
                        ),
                        const SizedBox(width: QurafySpacing.space2),
                        ThemeSwatch(
                          paperColor: const Color(0xFFF4EFEB),
                          accentColor: const Color(0xFFB8860B),
                          isSelected: false,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Tema Mushaf masuk Roadmap Phase 2.')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: QurafySpacing.space6),
          ],
        ),
      ),
    );
  }
}
