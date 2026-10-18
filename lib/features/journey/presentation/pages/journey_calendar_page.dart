import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../widgets/journey_day_agenda_sheet.dart';
import '../widgets/journey_dummy_data.dart';
import '../widgets/journey_month_grid.dart';

/// Kalender Journey — satu sumber waktu untuk seluruh perjalanan khatam.
///
/// Desain modern, clean, dan lapang dengan gestur swipe bulan vertikal.
class JourneyCalendarPage extends StatefulWidget {
  const JourneyCalendarPage({super.key});

  @override
  State<JourneyCalendarPage> createState() => _JourneyCalendarPageState();
}

class _JourneyCalendarPageState extends State<JourneyCalendarPage> {
  static const int _basePage = 1200; // Index dasar untuk bulan berjalan

  late final DateTime _baseMonth;
  late final PageController _pageController;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _baseMonth = DateTime(now.year, now.month);
    _visibleMonth = _baseMonth;
    _pageController = PageController(initialPage: _basePage);
  }

  @override
  void dispose() {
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

  void _jumpToToday() {
    if (!_isCurrentMonth) {
      _pageController.animateToPage(
        _basePage,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOutCubic,
      );
    }
    JourneyDayAgendaSheet.show(context, date: DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(
                  LucideIcons.arrowLeft,
                  size: 20.0,
                  color: colors.ink,
                ),
                onPressed: () => Navigator.of(context).pop(),
                splashRadius: 20.0,
              )
            : null,
        title: Padding(
          padding: EdgeInsets.only(
            left: Navigator.canPop(context) ? 0.0 : 16.0,
          ),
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
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Header nama hari tetap di atas
            const JourneyDayHeader(),
            // Grid bulan dapat digeser vertikal ke atas / ke bawah
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                onPageChanged: (page) {
                  setState(() {
                    _visibleMonth = _monthForPage(page);
                  });
                },
                itemBuilder: (context, page) {
                  final month = _monthForPage(page);
                  final weeks = JourneyDummyData.buildMonthWeeks(month);

                  return JourneyWeeksGrid(
                    weeks: weeks,
                    onDayTapped: (date) {
                      JourneyDayAgendaSheet.show(context, date: date);
                    },
                  );
                },
              ),
            ),
            // Legenda minimalis tetap di bawah
            const JourneyLegendFooter(),
          ],
        ),
      ),
    );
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
}
