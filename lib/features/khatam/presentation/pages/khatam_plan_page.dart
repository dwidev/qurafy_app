import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/read/presentation/widgets/focus_mode_sheet.dart';
import 'package:qurafy_app/core/widgets/qf_consistency_heatmap.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_active_plan.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/create_plan_sheet.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_empty_state.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/plan_timeline_list.dart';

class KhatamPlanPage extends StatefulWidget {
  const KhatamPlanPage({super.key});

  @override
  State<KhatamPlanPage> createState() => _KhatamPlanPageState();
}

class _KhatamPlanPageState extends State<KhatamPlanPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _plannerTabIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  int _plannerTabIndex = 0; // 0 = Terbaru & Mendatang, 1 = Perjalanan Penuh

  void _showCreatePlanSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const CreatePlanSheet(),
    );
  }

  final List<TimelineItem> _timelineItems = [
    const TimelineItem(
      dayNumber: 1,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: '28 Agt',
      status: TimelineItemStatus.completed,
    ),
    const TimelineItem(
      dayNumber: 2,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: '28 Agt',
      status: TimelineItemStatus.completed,
    ),
    const TimelineItem(
      dayNumber: 3,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: 'Today',
      status: TimelineItemStatus.inProgress,
    ),
    const TimelineItem(
      dayNumber: 4,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: 'Tomorrow',
      status: TimelineItemStatus.pending,
    ),
    const TimelineItem(
      dayNumber: 5,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: '31 Agt',
      status: TimelineItemStatus.missed,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return ValueListenableBuilder<KhatamPlan?>(
      valueListenable: GetActivePlan.instance,
      builder: (context, activePlan, child) {
        final hasActivePlan = activePlan != null;

        return Scaffold(
          appBar: AppBar(
            actions: hasActivePlan
                ? [
                    Container(
                      margin: EdgeInsets.only(right: QurafySpacing.space3),
                      child: IconButton(
                        onPressed: _showCreatePlanSheet,
                        icon: Icon(
                          LucideIcons.edit2,
                          color: colors.body,
                          size: QurafySpacing.space4,
                        ),
                      ),
                    ),
                  ]
                : null,
            centerTitle: false,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Khatam Planner',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                  ),
                ),
                Text(
                  hasActivePlan ? 'Ramadhan Challenge' : 'Khatam Planner',
                  style: typography.caption.copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          body: hasActivePlan
              ? Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: QurafySpacing.space4,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 3. Card Progress
                            const SizedBox(height: QurafySpacing.space4),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(
                                QurafySpacing.space4,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: colors.edgeSoft,
                                  width: 1,
                                ),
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
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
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
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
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
                              padding: const EdgeInsets.all(
                                QurafySpacing.space4,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF0F0F0F)
                                    : Colors.black,
                                borderRadius: BorderRadius.circular(20),
                                border: isDark
                                    ? Border.all(color: colors.edge, width: 1)
                                    : null,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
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
                                          color: Colors.white.withValues(
                                            alpha: 0.15,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            100,
                                          ),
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
                                      onPressed: () {
                                        showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          backgroundColor: Colors.transparent,
                                          builder: (sheetContext) => FocusModeSheet(
                                            onStart: (isPhysical, isFocusMode) {
                                              if (isPhysical) {
                                                context.push(
                                                  '${AppRouter.physicalTimerPath}?focus=' +
                                                      isFocusMode.toString(),
                                                );
                                              } else {
                                                context.push(
                                                  '${AppRouter.readerPath}?mode=khatam&focus=' +
                                                      isFocusMode.toString(),
                                                );
                                              }
                                            },
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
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
                            QfConsistencyHeatmap(
                              title: 'Konsistensi',
                              subtitle: 'Laporan Harian',
                              days: List.generate(30, (index) {
                                if (index < 2) {
                                  return const QfHeatmapDay(
                                    status: QfHeatmapDayStatus.completed,
                                    isToday: false,
                                  );
                                } else if (index == 2) {
                                  return const QfHeatmapDay(
                                    status: QfHeatmapDayStatus.upcoming,
                                    isToday: true,
                                  );
                                } else if (index == 4) {
                                  return const QfHeatmapDay(
                                    status: QfHeatmapDayStatus.missed,
                                    isToday: false,
                                  );
                                } else {
                                  return const QfHeatmapDay(
                                    status: QfHeatmapDayStatus.upcoming,
                                    isToday: false,
                                  );
                                }
                              }),
                            ),
                            const SizedBox(height: QurafySpacing.space4),

                            // 6. Tab Switcher
                            TabBar(
                              controller: _tabController,
                              padding: EdgeInsets.zero,
                              tabs: const [
                                Tab(text: 'Terbaru & Mendatang'),
                                Tab(text: 'Perjalanan Penuh'),
                              ],
                              labelColor: colors.ink,
                              unselectedLabelColor: colors.faint,
                              labelStyle: typography.body.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              unselectedLabelStyle: typography.body.copyWith(
                                fontWeight: FontWeight.normal,
                                fontSize: 14,
                              ),
                              indicatorColor: colors.ink,
                              indicatorSize: TabBarIndicatorSize.label,
                              dividerColor: Colors.transparent,
                              tabAlignment: TabAlignment.start,
                              isScrollable: true,
                              labelPadding: const EdgeInsets.only(right: 16),
                            ),
                            const SizedBox(height: QurafySpacing.space3),

                            // 7. List item jadwal
                            Column(
                              children: List.generate(
                                _plannerTabIndex == 0
                                    ? 3
                                    : _timelineItems.length,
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
                                      border: Border.all(
                                        color: colors.edgeSoft,
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: colors.edgeSoft,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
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
                                                style: typography.caption
                                                    .copyWith(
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
                )
              : KhatamEmptyState(onCreatePlanPressed: _showCreatePlanSheet),
        );
      },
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
}
