import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/overlays/qf_blur_overlay.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/widgets/trophy_badge.dart';
import '../../../ramadan/domain/entities/ramadan_plan_timing.dart';
import '../../../ramadan/presentation/state/ramadan_preview_mode.dart';
import '../../domain/entities/khatam_plan.dart';
import '../utils/plan_formatters.dart';

/// Overlay Ramadan di [KhatamPlanPage] untuk rencana khatam aktif.
///
/// Tampil sebagai overlay blur satu kali per pengguna/rencana saat tema
/// Ramadan aktif dan [plan] bersinggungan dengan Ramadan 1448 H:
/// - Kedua varian (khatam di bulan Ramadan maupun lewat Ramadan) menampilkan
///   dua lencana eksklusif (Ramadan 1448 H dan Khatam Ramadan 1448 H) berjajar
///   horizontal di tengah.
///
/// Dilengkapi info lencana eksklusif, tombol tutup, switch dummy pratinjau
/// varian, dan tombol teks "Mulai perjalanan". Overlay tampil setiap kali
/// pengguna masuk ke Khatam Planner (bukan banner inline).
class RamadanPlannerContextBanner extends StatefulWidget {
  static const Key bannerKey = ValueKey('ramadan_planner_context_banner');
  static const Key afterBannerKey = ValueKey('ramadan_planner_banner_after');
  static const Key duringBannerKey = ValueKey('ramadan_planner_banner_during');
  static const Key startJourneyKey = ValueKey('ramadan_planner_start_journey');
  static const Key adjustKhatamKey = ValueKey('ramadan_planner_adjust_khatam');
  static const Key saveTargetKey = ValueKey('ramadan_planner_save_target');
  static const Key backButtonKey = ValueKey('ramadan_planner_overlay_back');
  static const Key calendarDayKey = ValueKey('ramadan_planner_calendar_day');
  static const Key dummySwitchKey = ValueKey('ramadan_planner_dummy_switch');
  static const Key closeButtonKey = ValueKey('ramadan_planner_banner_close');
  static const Key khatamBadgeKey = ValueKey('ramadan_planner_badge_khatam');
  static const Key presenceBadgeKey = ValueKey(
    'ramadan_planner_badge_presence',
  );

  static final ValueNotifier<int> _plannerEntryTick = ValueNotifier<int>(0);

  /// Memberi tahu overlay bahwa pengguna baru saja masuk kembali ke tab
  /// Khatam Planner sehingga overlay dapat tampil lagi.
  static void notifyPlannerEntry() {
    _plannerEntryTick.value++;
  }

  /// Dipertahankan untuk kompatibilitas pengujian; overlay tidak lagi
  /// menyimpan status tutup lintas kunjungan halaman.
  static void resetDismissed() {}

  final KhatamPlan? plan;
  final ValueChanged<DateTime>? onSaveTarget;
  final EdgeInsetsGeometry margin;

  const RamadanPlannerContextBanner({
    super.key,
    required this.plan,
    this.onSaveTarget,
    this.margin = EdgeInsets.zero,
  });

  @override
  State<RamadanPlannerContextBanner> createState() =>
      _RamadanPlannerContextBannerState();
}

class _RamadanPlannerContextBannerState
    extends State<RamadanPlannerContextBanner> {
  bool _showing = false;
  bool _dismissedThisVisit = false;

  @override
  void initState() {
    super.initState();
    RamadanPreviewMode.instance.addListener(_scheduleMaybeShow);
    RamadanPlannerContextBanner._plannerEntryTick.addListener(
      _onPlannerEntered,
    );
    _scheduleMaybeShow();
  }

  void _onPlannerEntered() {
    _dismissedThisVisit = false;
    _scheduleMaybeShow();
  }

  @override
  void didUpdateWidget(covariant RamadanPlannerContextBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan?.id != widget.plan?.id ||
        oldWidget.plan?.targetDate != widget.plan?.targetDate) {
      _dismissedThisVisit = false;
      _scheduleMaybeShow();
    }
  }

  @override
  void dispose() {
    RamadanPreviewMode.instance.removeListener(_scheduleMaybeShow);
    RamadanPlannerContextBanner._plannerEntryTick.removeListener(
      _onPlannerEntered,
    );
    super.dispose();
  }

  void _scheduleMaybeShow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeShow();
    });
  }

  Future<void> _maybeShow() async {
    if (!mounted ||
        _showing ||
        _dismissedThisVisit ||
        !RamadanPreviewMode.instance.isEnabled) {
      return;
    }
    final plan = widget.plan;
    if (plan == null) return;
    final timing = RamadanPlanTiming.resolve(
      startDate: plan.startDate,
      targetDate: plan.targetDate,
    );
    if (timing == RamadanPlanTiming.none) return;
    _showing = true;

    await QfBlurOverlay.show<void>(
      context,
      semanticsLabel: context.l10n.ramadanOverlayInfo,
      child: _RamadanPlannerOverlay(
        plan: plan,
        initialAfter: timing == RamadanPlanTiming.afterRamadan,
        onSaveTarget: widget.onSaveTarget,
      ),
    );
    _showing = false;
    if (!mounted) return;
    _dismissedThisVisit = true;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Isi overlay dua halaman: halaman pengantar lencana dan halaman atur ulang
/// target dengan kalender Ramadan.
class _RamadanPlannerOverlay extends StatefulWidget {
  final KhatamPlan plan;
  final bool initialAfter;
  final ValueChanged<DateTime>? onSaveTarget;

  const _RamadanPlannerOverlay({
    required this.plan,
    required this.initialAfter,
    this.onSaveTarget,
  });

  @override
  State<_RamadanPlannerOverlay> createState() => _RamadanPlannerOverlayState();
}

class _RamadanPlannerOverlayState extends State<_RamadanPlannerOverlay> {
  static const double _badgeSize = 88.0;

  late bool _after = widget.initialAfter;
  late final PageController _pageController;
  int _pageIndex = 0;

  late final DateTime _minAllowed;
  late final DateTime _maxAllowed;
  late DateTime _selectedDate;
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    final today = todayDate();
    final tomorrow = today.add(const Duration(days: 1));
    final maxAllowed = RamadanPlanTimingWindow.end.subtract(
      const Duration(days: 1),
    );
    var minAllowed = tomorrow.isAfter(RamadanPlanTimingWindow.start)
        ? tomorrow
        : RamadanPlanTimingWindow.start;
    if (minAllowed.isAfter(maxAllowed)) minAllowed = maxAllowed;
    _maxAllowed = maxAllowed;
    _minAllowed = minAllowed;
    _selectedDate = _maxAllowed;
    _displayedMonth = DateTime(_maxAllowed.year, _maxAllowed.month);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _canShowMonth(DateTime month) {
    final value = month.year * 12 + month.month;
    final min = _minAllowed.year * 12 + _minAllowed.month;
    final max = _maxAllowed.year * 12 + _maxAllowed.month;
    return value > min && value < max;
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  void _close() => Navigator.of(context).pop();

  void _handleSaveTarget() {
    final date = _selectedDate;
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onSaveTarget?.call(date);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: QurafyTheme.dark,
      child: Builder(
        builder: (context) {
          final colors = context.colors;
          return Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                Positioned.fill(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (index) =>
                        setState(() => _pageIndex = index),
                    children: [
                      _buildIntroPage(context),
                      _buildAdjustPage(context),
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: SafeArea(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: _pageIndex == 1 ? 1.0 : 0.0,
                      child: IgnorePointer(
                        ignoring: _pageIndex != 1,
                        child: IconButton(
                          key: RamadanPlannerContextBanner.backButtonKey,
                          onPressed: () => _goToPage(0),
                          tooltip: context.l10n.ramadanOverlayBack,
                          icon: Icon(
                            LucideIcons.arrowLeft,
                            size: 20.0,
                            color: colors.body,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: QurafySpacing.space2,
                        right: QurafySpacing.space2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.scale(
                            scale: 0.72,
                            child: Switch.adaptive(
                              key: RamadanPlannerContextBanner.dummySwitchKey,
                              value: _after,
                              activeTrackColor: colors.accent,
                              onChanged: (value) =>
                                  setState(() => _after = value),
                            ),
                          ),
                          IconButton(
                            key: RamadanPlannerContextBanner.closeButtonKey,
                            onPressed: _close,
                            tooltip: context.l10n.ramadanPlannerBannerCloseTooltip,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 48.0,
                              minHeight: 48.0,
                            ),
                            style: IconButton.styleFrom(
                              minimumSize: const Size(48.0, 48.0),
                              tapTargetSize: MaterialTapTargetSize.padded,
                            ),
                            icon: Icon(
                              LucideIcons.x,
                              size: 20.0,
                              color: colors.body,
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildIntroPage(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final presenceTrophy = milestoneTrophyByCode('ramadan_presence_2027');
    final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24.0, 72.0, 24.0, 40.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420.0),
            child: Column(
              key: _after
                  ? RamadanPlannerContextBanner.afterBannerKey
                  : RamadanPlannerContextBanner.duringBannerKey,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _after
                      ? l10n.ramadanCreateAfterTitle
                      : l10n.ramadanCreateDuringTitle,
                  textAlign: TextAlign.center,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 21.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  _after
                      ? l10n.ramadanOverlayAfterSubtitle
                      : l10n.ramadanOverlayDuringSubtitle,
                  textAlign: TextAlign.center,
                  style: typography.body.copyWith(
                    color: colors.muted,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space5),
                Text(
                  l10n.ramadanOverlayInfo,
                  textAlign: TextAlign.center,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _OverlayBadge(
                      key: RamadanPlannerContextBanner.presenceBadgeKey,
                      trophy: presenceTrophy,
                      label: l10n.ramadanCollectionPresenceTitle,
                      badgeSize: _badgeSize,
                      colors: colors,
                      typography: typography,
                    ),
                    const SizedBox(width: 20.0),
                    _OverlayBadge(
                      key: RamadanPlannerContextBanner.khatamBadgeKey,
                      trophy: khatamTrophy,
                      label: l10n.ramadanCollectionKhatamTitle,
                      badgeSize: _badgeSize,
                      colors: colors,
                      typography: typography,
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space5),
                if (_after) ...[
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      key: RamadanPlannerContextBanner.adjustKhatamKey,
                      onPressed: () => _goToPage(1),
                      style: TextButton.styleFrom(
                        backgroundColor: colors.ink,
                        foregroundColor: colors.surface,
                        minimumSize: const Size.fromHeight(50.0),
                        padding: const EdgeInsets.symmetric(
                          horizontal: QurafySpacing.space5,
                          vertical: 13.0,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999.0),
                        ),
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      child: Text(
                        l10n.ramadanOverlayAdjustCta,
                        textAlign: TextAlign.center,
                        style: typography.label.copyWith(
                          color: colors.surface,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6.0),
                ],
                TextButton(
                  key: RamadanPlannerContextBanner.startJourneyKey,
                  onPressed: _close,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.ink,
                    minimumSize: const Size(88.0, 48.0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space4,
                      vertical: QurafySpacing.space3,
                    ),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.ramadanOverlayStart,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 15.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      Icon(
                        LucideIcons.arrowRight,
                        size: 17.0,
                        color: colors.ink,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAdjustPage(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final maxDateShort = formatLocalizedShortDate(context, _maxAllowed);
    // shortcut: ringkasan target dummy (604 halaman, 2 sesi) sampai data
    // jadwal asli tersedia; ganti dengan estimasi resmi dari plan/overview.
    final today = todayDate();
    final fromDate = today.isAfter(widget.plan.startDate)
        ? today
        : widget.plan.startDate;
    final activeDays = inclusiveDayCount(fromDate, _selectedDate).clamp(
      1,
      9999,
    );
    final remainingPages = (widget.plan.totalPages - widget.plan.readPages)
        .clamp(1, widget.plan.totalPages);
    final pagesPerDay = (remainingPages / activeDays).ceil();
    final pagesPerSession = (pagesPerDay / 2).ceil();

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24.0, 72.0, 24.0, 40.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420.0),
            child: Column(
              key: const ValueKey('ramadan_planner_adjust_page'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.ramadanOverlayAdjustTitle,
                  textAlign: TextAlign.center,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 21.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  l10n.ramadanOverlayAdjustSubtitle(maxDateShort),
                  textAlign: TextAlign.center,
                  style: typography.body.copyWith(
                    color: colors.muted,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space5),
                Container(
                  padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 12.0),
                  decoration: BoxDecoration(
                    color: colors.surface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(20.0),
                    border: Border.all(
                      color: colors.edge.withValues(alpha: 0.14),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: _canShowMonth(
                              DateTime(
                                _displayedMonth.year,
                                _displayedMonth.month - 1,
                              ),
                            )
                                ? () => setState(
                                    () => _displayedMonth = DateTime(
                                      _displayedMonth.year,
                                      _displayedMonth.month - 1,
                                    ),
                                  )
                                : null,
                            icon: Icon(
                              LucideIcons.chevronLeft,
                              size: 18.0,
                              color: colors.body,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .formatMonthYear(_displayedMonth),
                              textAlign: TextAlign.center,
                              style: typography.label.copyWith(
                                color: colors.ink,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _canShowMonth(
                              DateTime(
                                _displayedMonth.year,
                                _displayedMonth.month + 1,
                              ),
                            )
                                ? () => setState(
                                    () => _displayedMonth = DateTime(
                                      _displayedMonth.year,
                                      _displayedMonth.month + 1,
                                    ),
                                  )
                                : null,
                            icon: Icon(
                              LucideIcons.chevronRight,
                              size: 18.0,
                              color: colors.body,
                            ),
                          ),
                        ],
                      ),
                      _CalendarGrid(
                        month: _displayedMonth,
                        minDate: _minAllowed,
                        maxDate: _maxAllowed,
                        selectedDate: _selectedDate,
                        onSelected: (date) =>
                            setState(() => _selectedDate = date),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12.0),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14.0),
                  decoration: BoxDecoration(
                    color: colors.surface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16.0),
                    border: Border.all(
                      color: colors.edge.withValues(alpha: 0.14),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.ramadanOverlaySummaryTitle,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      _SummaryRow(
                        icon: LucideIcons.bookOpen,
                        label: l10n.ramadanOverlayDailyTarget,
                        value: l10n.ramadanOverlayDailyPages(pagesPerDay),
                        colors: colors,
                        typography: typography,
                      ),
                      const SizedBox(height: 10.0),
                      _SummaryRow(
                        icon: LucideIcons.layers,
                        label: l10n.ramadanOverlaySplitSessions,
                        value: l10n.ramadanOverlayPerSession(pagesPerSession),
                        colors: colors,
                        typography: typography,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12.0),
                Text(
                  l10n.ramadanPlannerTargetDateValue(
                    formatLocalizedShortDate(context, _selectedDate),
                  ),
                  textAlign: TextAlign.center,
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16.0),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    key: RamadanPlannerContextBanner.saveTargetKey,
                    onPressed: _handleSaveTarget,
                    style: TextButton.styleFrom(
                      backgroundColor: colors.ink,
                      foregroundColor: colors.surface,
                      minimumSize: const Size.fromHeight(50.0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space5,
                        vertical: 13.0,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999.0),
                      ),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    child: Text(
                      l10n.ramadanOverlaySaveTarget,
                      textAlign: TextAlign.center,
                      style: typography.label.copyWith(
                        color: colors.surface,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                      ),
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
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16.0, color: colors.muted),
        const SizedBox(width: 10.0),
        Expanded(
          child: Text(
            label,
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8.0),
        Text(
          value,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Kalender bulanan ringkas untuk memilih target khatam dalam rentang Ramadan.
class _CalendarGrid extends StatelessWidget {
  final DateTime month;
  final DateTime minDate;
  final DateTime maxDate;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelected;

  const _CalendarGrid({
    required this.month,
    required this.minDate,
    required this.maxDate,
    required this.selectedDate,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final localizations = MaterialLocalizations.of(context);
    final firstDayOfWeek = localizations.firstDayOfWeekIndex;
    final narrowWeekdays = localizations.narrowWeekdays;
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = (firstOfMonth.weekday % 7 - firstDayOfWeek + 7) % 7;
    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final today = todayDate();

    final weekdayRow = Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Center(
              child: Text(
                narrowWeekdays[(firstDayOfWeek + i) % 7],
                style: typography.caption.copyWith(
                  color: colors.muted.withValues(alpha: 0.7),
                  fontSize: 11.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );

    final weekRows = <Widget>[];
    for (var rowStart = 0; rowStart < totalCells; rowStart += 7) {
      weekRows.add(
        Row(
          children: [
            for (var col = 0; col < 7; col++)
              Expanded(
                child: Builder(
                  builder: (context) {
                    final cell = rowStart + col;
                    final day = cell - leading + 1;
                    if (day < 1 || day > daysInMonth) {
                      return const SizedBox(height: 40.0);
                    }
                    final date = DateTime(month.year, month.month, day);
                    final enabled =
                        !date.isBefore(minDate) && !date.isAfter(maxDate);
                    final selected = isSameDate(date, selectedDate);
                    final isToday = isSameDate(date, today);
                    return SizedBox(
                      height: 40.0,
                      child: Center(
                        child: InkResponse(
                          key: ValueKey(
                            'ramadan_planner_calendar_day_${formatIsoDate(date)}',
                          ),
                          onTap: enabled ? () => onSelected(date) : null,
                          radius: 22.0,
                          child: Container(
                            width: 34.0,
                            height: 34.0,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected ? colors.ink : Colors.transparent,
                              border: !selected && isToday && enabled
                                  ? Border.all(color: colors.body, width: 1.0)
                                  : null,
                            ),
                            child: Text(
                              '$day',
                              style: typography.caption.copyWith(
                                color: selected
                                    ? colors.surface
                                    : enabled
                                    ? colors.ink
                                    : colors.muted.withValues(alpha: 0.32),
                                fontSize: 13.0,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        weekdayRow,
        const SizedBox(height: 4.0),
        ...weekRows,
      ],
    );
  }
}

class _OverlayBadge extends StatelessWidget {
  final MilestoneTrophy? trophy;
  final String label;
  final double badgeSize;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _OverlayBadge({
    super.key,
    required this.trophy,
    required this.label,
    required this.badgeSize,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trophy != null)
            ExcludeSemantics(
              child: TrophyBadge(
                target: trophy!.target,
                tier: trophy!.tier,
                achieved: true,
                size: badgeSize,
                shape: trophy!.shape,
                icon: trophy!.icon,
                customLabel: trophy!.customLabel,
              ),
            ),
          const SizedBox(height: 10.0),
          Text(
            label,
            textAlign: TextAlign.center,
            style: typography.caption.copyWith(
              color: colors.ink,
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
