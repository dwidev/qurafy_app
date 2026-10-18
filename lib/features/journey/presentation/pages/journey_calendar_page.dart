import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../widgets/journey_dummy_data.dart';
import '../widgets/journey_month_grid.dart';
import '../widgets/journey_timeline_view.dart';

/// Kalender Journey — satu sumber waktu untuk seluruh perjalanan tilawah.
///
/// Animasi Parallax/Push Sinkron:
/// - Header nama hari (Sen-Min) diam di tempatnya (terkunci di atas).
/// - Saat tanggal diklik: Grid bulan menutup terdorong ke ATAS,
///   dibarengi halaman detail (strip tanggal bulat + timeline) meluncur naik dari BAWAH ke ATAS.
/// - Saat kembali: Detail meluncur turun ke bawah, grid bulan turun kembali ke posisi semula.
class JourneyCalendarPage extends StatefulWidget {
  const JourneyCalendarPage({super.key});

  @override
  State<JourneyCalendarPage> createState() => _JourneyCalendarPageState();
}

class _JourneyCalendarPageState extends State<JourneyCalendarPage>
    with SingleTickerProviderStateMixin {
  static const int _basePage = 1200;

  late final DateTime _baseMonth;
  late final PageController _pageController;
  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  late DateTime _weekStart;

  late final AnimationController _slideController;
  late final Animation<Offset> _monthSlideOffset;
  late final Animation<Offset> _detailSlideOffset;

  bool _isTimelineOpen = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _baseMonth = DateTime(now.year, now.month);
    _visibleMonth = _baseMonth;
    _selectedDate = DateTime(now.year, now.month, now.day);
    _weekStart = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - 1),
    );
    _pageController = PageController(initialPage: _basePage);

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    final curved = CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInOutCubicEmphasized,
      reverseCurve: Curves.easeInOutCubic,
    );

    // 1. Grid bulan meluncur menutup naik ke ATAS
    _monthSlideOffset = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.0, -1.0),
    ).animate(curved);

    // 2. Page detail meluncur naik dari BAWAH ke ATAS
    _detailSlideOffset = Tween<Offset>(
      begin: const Offset(0.0, 1.0),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  DateTime _monthForPage(int page) {
    final offset = page - _basePage;
    return DateTime(_baseMonth.year, _baseMonth.month + offset);
  }

  bool get _isCurrentMonth =>
      _visibleMonth.year == _baseMonth.year &&
      _visibleMonth.month == _baseMonth.month;

  void _onDayTappedInGrid(DateTime date) {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedDate = date;
      _weekStart = date.subtract(Duration(days: date.weekday - 1));
      _isTimelineOpen = true;
    });
    _slideController.forward();
  }

  void _onDateSelectedInTimeline(DateTime date) {
    if (_selectedDate == date) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDate = date;
    });
  }

  void _switchToMonthGrid() {
    _slideController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _isTimelineOpen = false;
        });
      }
    });
  }

  void _previousWeek() {
    setState(() {
      _weekStart = _weekStart.subtract(const Duration(days: 7));
      _selectedDate = _weekStart;
    });
  }

  void _nextWeek() {
    setState(() {
      _weekStart = _weekStart.add(const Duration(days: 7));
      _selectedDate = _weekStart;
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (!_isTimelineOpen) {
      if (!_isCurrentMonth) {
        _pageController.animateToPage(
          _basePage,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOutCubic,
        );
      }
    } else {
      setState(() {
        _selectedDate = today;
        _weekStart = today.subtract(Duration(days: today.weekday - 1));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final schedules = JourneyDummyData.schedulesFor(_selectedDate.day);
    final weekDays = List.generate(7, (i) => _weekStart.add(Duration(days: i)));

    return PopScope(
      canPop: !_isTimelineOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isTimelineOpen) {
          _switchToMonthGrid();
        }
      },
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: _buildAppBar(colors, typography),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              // 1. Header Nama Hari (Sen - Min) SELALU TETAP DI POSISINYA
              const JourneyDayHeader(),
              Divider(height: 1.0, color: colors.edgeSoft),

              // 2. Container Transisi Sinkron: Grid Bulan dorong ke atas, Page Detail naik dari bawah
              Expanded(
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // A. Grid Bulan: Menutup meluncur ke ATAS
                      AnimatedBuilder(
                        animation: _slideController,
                        builder: (context, child) {
                          final isDetailFullyOpen =
                              _isTimelineOpen && _slideController.isCompleted;
                          if (isDetailFullyOpen) return const SizedBox.shrink();
                          return child!;
                        },
                        child: SlideTransition(
                          position: _monthSlideOffset,
                          child: Container(
                            color: colors.surface,
                            child: Column(
                              children: [
                                Expanded(
                                  child: PageView.builder(
                                    controller: _pageController,
                                    scrollDirection: Axis.vertical,
                                    physics: _isTimelineOpen
                                        ? const NeverScrollableScrollPhysics()
                                        : const PageScrollPhysics(),
                                    onPageChanged: (page) {
                                      setState(() {
                                        _visibleMonth = _monthForPage(page);
                                      });
                                    },
                                    itemBuilder: (context, page) {
                                      final month = _monthForPage(page);
                                      final monthWeeks =
                                          JourneyDummyData.buildMonthWeeks(
                                            month,
                                          );

                                      return JourneyWeeksGrid(
                                        weeks: monthWeeks,
                                        selectedDate: _selectedDate,
                                        onDayTapped: _onDayTappedInGrid,
                                      );
                                    },
                                  ),
                                ),
                                const JourneyLegendFooter(),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // B. Page Detail (Strip Tanggal Bulat + Timeline): Meluncur naik dari BAWAH
                      AnimatedBuilder(
                        animation: _slideController,
                        builder: (context, child) {
                          final isGridFullyOpen =
                              !_isTimelineOpen && _slideController.isDismissed;
                          if (isGridFullyOpen) return const SizedBox.shrink();
                          return child!;
                        },
                        child: SlideTransition(
                          position: _detailSlideOffset,
                          child: Container(
                            color: colors.surface,
                            child: Column(
                              children: [
                                // Strip 7 Hari Tanggal Bulat
                                GestureDetector(
                                  onHorizontalDragEnd: (details) {
                                    if (details.primaryVelocity != null) {
                                      if (details.primaryVelocity! < -200) {
                                        _nextWeek();
                                      } else if (details.primaryVelocity! >
                                          200) {
                                        _previousWeek();
                                      }
                                    }
                                  },
                                  child: Container(
                                    color: colors.surface,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8.0,
                                    ),
                                    child: Row(
                                      children: [
                                        for (final date in weekDays)
                                          Expanded(
                                            child: _DetailDateCell(
                                              date: date,
                                              isSelected: _isSameDay(
                                                date,
                                                _selectedDate,
                                              ),
                                              onTap: () =>
                                                  _onDateSelectedInTimeline(
                                                    date,
                                                  ),
                                              colors: colors,
                                              typography: typography,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                Divider(height: 1.0, color: colors.edgeSoft),

                                // Timeline Jadwal Vertikal
                                Expanded(
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    child: KeyedSubtree(
                                      key: ValueKey<int>(_selectedDate.day),
                                      child: JourneyTimelineView(
                                        selectedDate: _selectedDate,
                                        schedules: schedules,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(dynamic colors, dynamic typography) {
    if (_isTimelineOpen) {
      return AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, size: 20.0, color: colors.ink),
          onPressed: _switchToMonthGrid,
          splashRadius: 20.0,
        ),
        title: InkWell(
          onTap: _switchToMonthGrid,
          borderRadius: BorderRadius.circular(8.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Minggu Ini',
                      style: typography.caption.copyWith(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w500,
                        color: colors.muted,
                      ),
                    ),
                    if (_isSameDay(_selectedDate, DateTime.now())) ...[
                      const SizedBox(width: 6.0),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.0,
                          vertical: 1.5,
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
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: colors.accentDeep,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 1.5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formattedSelectedDate(_selectedDate),
                      style: typography.heading.copyWith(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    Icon(
                      LucideIcons.calendar,
                      size: 15.0,
                      color: colors.accent,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Lihat Bulan Penuh',
            onPressed: _switchToMonthGrid,
            icon: Icon(LucideIcons.layoutGrid, size: 20.0, color: colors.muted),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0, left: 4.0),
            child: InkWell(
              onTap: () => context.push(AppRouter.quranReaderPath),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              child: Container(
                width: 34.0,
                height: 34.0,
                decoration: BoxDecoration(
                  color: colors.ink,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons.plus,
                  size: 18.0,
                  color: colors.surface,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return AppBar(
      backgroundColor: colors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 0,
      leading: Navigator.canPop(context)
          ? IconButton(
              icon: Icon(LucideIcons.arrowLeft, size: 20.0, color: colors.ink),
              onPressed: () => Navigator.of(context).pop(),
              splashRadius: 20.0,
            )
          : null,
      title: Padding(
        padding: EdgeInsets.only(left: Navigator.canPop(context) ? 0.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _monthName(_visibleMonth.month, _visibleMonth.year),
              style: typography.heading.copyWith(
                fontSize: 18.0,
                fontWeight: FontWeight.w700,
                color: colors.ink,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 1.0),
            Text(
              _hijriSubtitle(_visibleMonth),
              style: typography.caption.copyWith(
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
                color: colors.muted,
              ),
            ),
          ],
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: IconButton(
            tooltip: 'Hari Ini',
            onPressed: _jumpToToday,
            splashRadius: 20.0,
            icon: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  LucideIcons.calendarDays,
                  size: 20.0,
                  color: _isCurrentMonth ? colors.muted : colors.accent,
                ),
                if (!_isCurrentMonth)
                  Positioned(
                    top: -1.0,
                    right: -1.0,
                    child: Container(
                      width: 6.0,
                      height: 6.0,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String _monthName(int month, int year) {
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
    return '${months[month - 1]} $year';
  }

  static String _hijriSubtitle(DateTime month) {
    const hijriMonths = [
      'Rajab',
      'Sya\'ban',
      'Ramadhan',
      'Syawwal',
      'Dzulqa\'dah',
      'Dzulhijjah',
      'Muharram',
      'Safar',
      'Rabi\'ul Awwal',
      'Rabi\'ul Akhir',
      'Jumadil Ula',
      'Jumadil Akhir',
    ];
    final hijriName = hijriMonths[(month.month + 8) % 12];
    return '$hijriName 1448 H';
  }

  static String _formattedSelectedDate(DateTime date) {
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
    final dayStr = days[date.weekday - 1];
    final monthStr = months[date.month - 1];
    final shortYear = '${date.year}'.substring(2);
    return '${date.day} $monthStr, $shortYear  $dayStr';
  }
}

/// Sel tanggal pada mode detail timeline (bersih, penanda bar atas, tanpa circle, dengan dot event).
class _DetailDateCell extends StatelessWidget {
  final DateTime date;
  final bool isSelected;
  final VoidCallback onTap;
  final dynamic colors;
  final dynamic typography;

  const _DetailDateCell({
    required this.date,
    required this.isSelected,
    required this.onTap,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final hasEvent = JourneyDummyData.schedulesFor(date.day).isNotEmpty;

    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Penanda garis atas saat tanggal terpilih aktif
              Container(
                width: 16.0,
                height: 2.5,
                decoration: BoxDecoration(
                  color: isSelected ? colors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
              const SizedBox(height: 6.0),

              // Nomor tanggal bersih tanpa background circle
              SizedBox(
                height: 22.0,
                child: Center(
                  child: Text(
                    '${date.day}',
                    style: typography.body.copyWith(
                      fontSize: 14.5,
                      fontWeight: (isSelected || isToday)
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? colors.accent
                          : (isToday ? colors.accentDeep : colors.ink),
                      height: 1.0,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 4.0),

              // Dot penanda jika ada event/jadwal di tanggal ini
              Container(
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  color: hasEvent
                      ? (isSelected
                            ? colors.accent
                            : (colors.ink as Color).withValues(alpha: 0.6))
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
