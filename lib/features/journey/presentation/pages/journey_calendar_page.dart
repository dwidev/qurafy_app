import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/failure_copy.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../../haid/domain/entities/haid_pause.dart';
import '../../../haid/presentation/bloc/haid_cubit.dart';
import '../../domain/entities/calendar_month.dart';
import '../bloc/calendar_bloc.dart';
import '../bloc/calendar_event.dart';
import '../bloc/calendar_state.dart';
import '../bloc/calendar_ui_mapper.dart';
import '../widgets/journey_month_grid.dart';
import '../widgets/journey_timeline_view.dart';

/// Kalender Journey — satu sumber waktu untuk seluruh perjalanan tilawah.
///
/// Animasi Parallax/Push Sinkron:
/// - Header nama hari (Sen-Min) diam di tempatnya (terkunci di atas).
/// - Saat tanggal diklik: Grid bulan menutup terdorong ke ATAS,
///   dibarengi halaman detail (strip tanggal bulat + timeline) meluncur naik dari BAWAH ke ATAS.
/// - Saat kembali: Detail meluncur turun ke bawah, grid bulan turun kembali ke posisi semula.
class JourneyCalendarPage extends StatelessWidget {
  const JourneyCalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => getIt<CalendarBloc>(),
      child: const _JourneyCalendarPageView(),
    );
  }
}

class _JourneyCalendarPageView extends StatefulWidget {
  const _JourneyCalendarPageView();

  @override
  State<_JourneyCalendarPageView> createState() =>
      _JourneyCalendarPageViewState();
}

class _JourneyCalendarPageViewState extends State<_JourneyCalendarPageView>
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

  /// Cache bulan per `yyyy-MM`, diisi dari hasil `CalendarMonthLoaded`.
  final Map<String, CalendarMonth> _monthCache = {};

  /// Cache agenda harian per `yyyy-MM-dd`, diisi dari `CalendarDayLoaded`.
  /// Memungkinkan pindah-pindah tanggal tanpa fetch ulang.
  final Map<String, CalendarDay> _dayCache = {};

  /// Nilai habit optimistis selama request simpan berjalan, per tanggal lalu
  /// habit. Hanya untuk tampilan; cache domain baru diubah setelah server
  /// mengonfirmasi. Dihapus saat sukses/gagal.
  final Map<String, Map<String, int>> _pendingHabitValues = {};

  /// Waktu mulai fetch per tanggal, untuk menahan skeleton minimum [minLoadMs].
  final Map<String, DateTime> _dayFetchStartedAt = {};

  /// Jeda minimum skeleton tampil sebelum data hari muncul (ms).
  static const int _minLoadMs = 400;

  /// Debounce fetch bulan saat scroll antar halaman — batalkan fetch bulan
  /// intermediate saat fling cepat, dan beri napas singkat supaya cross-fade
  /// skeleton terasa (bukan langsung melompat ke data).
  Timer? _monthFetchDebounce;

  /// Strip minggu berjalan (dari `GET /calendar/week`), untuk dot `hasContent`.
  CalendarWeek? _selectedWeek;

  /// Agenda hari yang sedang dipilih — diambil dari cache bila sudah ada.
  CalendarDay? get _selectedDay => _dayCache[_dateKey(_selectedDate)];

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

    _monthSlideOffset = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.0, -1.0),
    ).animate(curved);

    _detailSlideOffset = Tween<Offset>(
      begin: const Offset(0.0, 1.0),
      end: Offset.zero,
    ).animate(curved);

    // Render halaman (app bar + header) lebih dulu, beri jeda singkat supaya
    // spinner loading sempat terlihat, baru fetch data bulan awal.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) _fetchMonth(_baseMonth);
      });
    });
  }

  @override
  void dispose() {
    _monthFetchDebounce?.cancel();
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

  String _monthKey(DateTime month) =>
      '${month.year}-${month.month.toString().padLeft(2, '0')}';

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void _fetchMonth(DateTime month) {
    final key = _monthKey(month);
    if (_monthCache.containsKey(key)) return;
    context.read<CalendarBloc>().add(LoadCalendarMonthEvent(month: key));
  }

  void _scheduleMonthFetch(DateTime month) {
    _monthFetchDebounce?.cancel();
    _monthFetchDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _fetchMonth(month);
    });
  }

  void _fetchDay(DateTime date) {
    final key = _dateKey(date);
    if (_dayCache.containsKey(key)) return;
    _dayFetchStartedAt[key] = DateTime.now();
    context.read<CalendarBloc>().add(LoadCalendarDayEvent(key));
  }

  void _fetchWeek(DateTime date) {
    context.read<CalendarBloc>().add(
      LoadCalendarWeekEvent(date: _dateKey(date)),
    );
  }

  /// Tandai/batalkan habit pada tanggal yang sedang dipilih.
  ///
  /// Nilai absolut: tuntas → `0`; belum tuntas → target (mode `increment`)
  /// atau `1` (mode `done`), sesuai `PUT /habits/:id/entries/:date` §12.4.
  void _onHabitToggle(CalendarHabit habit) {
    final value = habit.isDone
        ? 0
        : habit.mode == 'increment'
        ? (habit.target ?? 1)
        : 1;

    final key = _dateKey(_selectedDate);
    final pending = _pendingHabitValues.putIfAbsent(key, () => {});
    if (pending.containsKey(habit.id)) return;
    pending[habit.id] = value;
    setState(() {});

    HapticFeedback.selectionClick();
    context.read<CalendarBloc>().add(
      ToggleCalendarHabitEvent(
        habitId: habit.id,
        date: _selectedDate,
        value: value,
      ),
    );
  }

  /// Server sudah mengonfirmasi entry; tambal cache lokal supaya grid,
  /// agenda, dan strip minggu berubah tanpa fetch ulang.
  void _applyHabitToggle(CalendarHabitToggled event) {
    setState(() {
      _clearPendingHabit(event.date, event.habitId, notify: false);
      final dayKey = _dateKey(event.date);
      final cachedDay = _dayCache[dayKey];
      final updatedDay = cachedDay == null
          ? null
          : CalendarUiMapper.applyHabitEntryToDay(
              cachedDay,
              habitId: event.habitId,
              value: event.value,
            );
      if (updatedDay != null) _dayCache[dayKey] = updatedDay;

      final monthKey = _monthKey(event.date);
      final month = _monthCache[monthKey];
      if (month != null) {
        _monthCache[monthKey] = CalendarUiMapper.applyHabitEntryToMonth(
          month,
          date: event.date,
          habitId: event.habitId,
          value: event.value,
        );
      }

      final week = _selectedWeek;
      if (updatedDay != null && week != null) {
        _selectedWeek = CalendarUiMapper.applyDayToWeek(week, updatedDay);
      }
    });
  }

  void _clearPendingHabit(DateTime date, String habitId, {bool notify = true}) {
    void clear() {
      final key = _dateKey(date);
      final pending = _pendingHabitValues[key];
      pending?.remove(habitId);
      if (pending != null && pending.isEmpty) {
        _pendingHabitValues.remove(key);
      }
    }

    if (notify) {
      setState(clear);
    } else {
      clear();
    }
  }

  /// Gabungkan nilai habit optimistis ke hari yang ditampilkan, tanpa mengubah
  /// cache domain — cache hanya diperbarui setelah server mengonfirmasi.
  CalendarDay _dayWithPendingHabits(CalendarDay day) {
    final pending = _pendingHabitValues[_dateKey(day.date)];
    if (pending == null || pending.isEmpty) return day;

    var result = day;
    for (final entry in pending.entries) {
      result = CalendarUiMapper.applyHabitEntryToDay(
        result,
        habitId: entry.key,
        value: entry.value,
      );
    }
    return result;
  }

  void _onDayTappedInGrid(DateTime date) {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedDate = date;
      _weekStart = date.subtract(Duration(days: date.weekday - 1));
      _isTimelineOpen = true;
    });
    _fetchDay(date);
    _fetchWeek(date);
    _slideController.forward();
  }

  void _onDateSelectedInTimeline(DateTime date) {
    if (_isSameDay(_selectedDate, date)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDate = date;
    });
    _fetchDay(date);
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
    _fetchDay(_selectedDate);
    _fetchWeek(_selectedDate);
  }

  void _nextWeek() {
    setState(() {
      _weekStart = _weekStart.add(const Duration(days: 7));
      _selectedDate = _weekStart;
    });
    _fetchDay(_selectedDate);
    _fetchWeek(_selectedDate);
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
      _fetchDay(today);
      _fetchWeek(today);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final haidState = context.watch<HaidCubit>().state;
    final haidDates = HaidPauseCalculator.haidDateKeys(
      haidState.periods,
      today: DateTime.now(),
    );

    return BlocListener<CalendarBloc, CalendarState>(
      listener: (context, state) {
        if (state is CalendarMonthLoaded) {
          final key = _monthKey(state.data.from);
          setState(() {
            _monthCache[key] = state.data;
          });
        } else if (state is CalendarDayLoaded) {
          final key = _dateKey(state.data.date);
          final startedAt = _dayFetchStartedAt[key];
          // Tahan skeleton minimum _minLoadMs hanya untuk data yang baru
          // di-fetch (bukan cache), supaya loading tidak terkesan selewat.
          final elapsed = startedAt == null
              ? _minLoadMs
              : DateTime.now().difference(startedAt).inMilliseconds;
          final remaining = (_minLoadMs - elapsed).clamp(0, _minLoadMs);
          Future.delayed(Duration(milliseconds: remaining), () {
            if (!mounted) return;
            setState(() {
              _dayCache[key] = state.data;
              _dayFetchStartedAt.remove(key);
            });
          });
        } else if (state is CalendarWeekLoaded) {
          setState(() {
            _selectedWeek = state.data;
          });
        } else if (state is CalendarHabitToggled) {
          _applyHabitToggle(state);
        } else if (state is CalendarHabitToggleFailed) {
          _clearPendingHabit(state.date, state.habitId);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  localizedFailureMessage(
                    context,
                    code: state.code,
                    message: state.message,
                  ),
                ),
              ),
            );
        }
      },
      child: PopScope(
        canPop: !_isTimelineOpen,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _isTimelineOpen) {
            _switchToMonthGrid();
          }
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: _buildAppBar(colors, typography),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                const JourneyDayHeader(),
                Divider(height: 1.0, color: colors.edgeSoft),

                Expanded(
                  child: ClipRect(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // A. Grid Bulan
                        AnimatedBuilder(
                          animation: _slideController,
                          builder: (context, child) {
                            final isDetailFullyOpen =
                                _isTimelineOpen && _slideController.isCompleted;
                            if (isDetailFullyOpen) {
                              return const SizedBox.shrink();
                            }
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
                                        final month = _monthForPage(page);
                                        setState(() {
                                          _visibleMonth = month;
                                        });
                                        _scheduleMonthFetch(month);
                                      },
                                      itemBuilder: (context, page) {
                                        final month = _monthForPage(page);
                                        final data =
                                            _monthCache[_monthKey(month)];
                                        // Cross-fade halus: grid tanggal polos →
                                        // grid berisi penanda jadwal.
                                        return AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 350,
                                          ),
                                          switchInCurve: Curves.easeOutCubic,
                                          switchOutCurve: Curves.easeInCubic,
                                          child: JourneyWeeksGrid(
                                            key: ValueKey(
                                              data == null
                                                  ? 'loading-${_monthKey(month)}'
                                                  : 'loaded-${_monthKey(month)}',
                                            ),
                                            month: month,
                                            data: data,
                                            selectedDate: _selectedDate,
                                            haidDates: haidDates,
                                            onDayTapped: _onDayTappedInGrid,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  JourneyLegendFooter(
                                    showHaidLegend: haidDates.isNotEmpty,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // B. Page Detail (Strip Tanggal + Timeline)
                        AnimatedBuilder(
                          animation: _slideController,
                          builder: (context, child) {
                            final isGridFullyOpen =
                                !_isTimelineOpen &&
                                _slideController.isDismissed;
                            if (isGridFullyOpen) {
                              return const SizedBox.shrink();
                            }
                            return child!;
                          },
                          child: SlideTransition(
                            position: _detailSlideOffset,
                            child: Container(
                              color: colors.surface,
                              child: Column(
                                children: [
                                  _buildWeekStrip(colors, typography),
                                  Divider(height: 1.0, color: colors.edgeSoft),
                                  Expanded(child: _buildTimeline()),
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
      ),
    );
  }

  Widget _buildWeekStrip(dynamic colors, dynamic typography) {
    final weekDays = List.generate(7, (i) => _weekStart.add(Duration(days: i)));

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity != null) {
          if (details.primaryVelocity! < -200) {
            _nextWeek();
          } else if (details.primaryVelocity! > 200) {
            _previousWeek();
          }
        }
      },
      child: Container(
        color: colors.surface,
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            for (final date in weekDays)
              Expanded(
                child: _DetailDateCell(
                  date: date,
                  isSelected: _isSameDay(date, _selectedDate),
                  hasEvent: _weekHasContent(date),
                  onTap: () => _onDateSelectedInTimeline(date),
                  colors: colors,
                  typography: typography,
                ),
              ),
          ],
        ),
      ),
    );
  }

  bool _weekHasContent(DateTime date) {
    final week = _selectedWeek;
    if (week == null) return false;
    for (final d in week.days) {
      if (_isSameDay(d.date, date)) return d.hasContent;
    }
    return false;
  }

  Widget _buildTimeline() {
    final day = _selectedDay;
    if (day == null) {
      return const _TimelineSkeleton();
    }
    final isFuture = _dateOnly(_selectedDate)
        .isAfter(_dateOnly(DateTime.now()));
    final pending = _pendingHabitValues[_dateKey(_selectedDate)];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: KeyedSubtree(
        key: ValueKey<String>(_dateKey(_selectedDate)),
        child: JourneyTimelineView(
          selectedDate: _selectedDate,
          day: _dayWithPendingHabits(day),
          busyHabitIds: pending?.keys.toSet() ?? const <String>{},
          onHabitToggle: isFuture ? null : _onHabitToggle,
        ),
      ),
    );
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  PreferredSizeWidget _buildAppBar(dynamic colors, dynamic typography) {
    if (_isTimelineOpen) {
      return AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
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
                      context.l10n.journeyThisWeek,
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
                          context.l10n.journeyToday,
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
                      _formattedSelectedDate(context, _selectedDate),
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
            tooltip: context.l10n.journeyViewFullMonth,
            onPressed: _switchToMonthGrid,
            icon: Icon(LucideIcons.layoutGrid, size: 20.0, color: colors.muted),
          ),
        ],
      );
    }

    return AppBar(
      backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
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
              _monthName(context, _visibleMonth),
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
            tooltip: context.l10n.journeyToday,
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

  static String _monthName(BuildContext context, DateTime month) {
    final locale = Localizations.localeOf(context).toString();
    return DateFormat('MMMM yyyy', locale).format(month);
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

  static String _formattedSelectedDate(BuildContext context, DateTime date) {
    final locale = Localizations.localeOf(context).toString();
    return DateFormat('d MMM, yy  EEE', locale).format(date);
  }
}

/// Sel tanggal pada mode detail timeline (bersih, penanda bar atas, tanpa circle, dengan dot event).
class _DetailDateCell extends StatelessWidget {
  final DateTime date;
  final bool isSelected;
  final bool hasEvent;
  final VoidCallback onTap;
  final dynamic colors;
  final dynamic typography;

  const _DetailDateCell({
    required this.date,
    required this.isSelected,
    required this.hasEvent,
    required this.onTap,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;

    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 16.0,
                height: 2.5,
                decoration: BoxDecoration(
                  color: isSelected ? colors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
              const SizedBox(height: 6.0),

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

/// Kerangka shimmer untuk timeline harian — tampil saat agenda masih dimuat.
class _TimelineSkeleton extends StatelessWidget {
  const _TimelineSkeleton();

  @override
  Widget build(BuildContext context) {
    return QfShimmer(
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 32.0),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kolom jam (kiri)
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    QfSkeleton(width: 40, height: 12),
                    SizedBox(height: 4),
                    QfSkeleton(width: 30, height: 10),
                  ],
                ),
                const SizedBox(width: 12),
                // Titik timeline
                const Padding(
                  padding: EdgeInsets.only(top: 4.0),
                  child: QfSkeleton.circle(size: 8),
                ),
                const SizedBox(width: 12),
                // Kartu jadwal
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 14.0,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16.0),
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.04),
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QfSkeleton(width: 160, height: 14),
                        SizedBox(height: 8),
                        QfSkeleton(width: 200, height: 11),
                        SizedBox(height: 10),
                        QfSkeleton(width: 120, height: 10),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
