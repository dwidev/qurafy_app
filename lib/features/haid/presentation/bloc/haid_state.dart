import 'package:equatable/equatable.dart';

import '../../domain/entities/haid_pause.dart';
import '../../domain/entities/haid_period.dart';
import '../../domain/entities/haid_summary.dart';

enum HaidStatus { initial, loading, ready, failure }

/// State tracker haid yang dipakai seluruh layar dan pembaca lintas fitur.
///
/// Semua angka prediksi berasal dari [summary] server. [enabled] dan
/// [quranNoticeEnabled] berasal dari `GET/PATCH /settings`, bukan preferensi
/// perangkat. Penanda prompt dan notice hanya hidup di memori sesi ini.
class HaidState extends Equatable {
  static const Object _unset = Object();

  final HaidStatus status;
  final List<HaidPeriod> periods;
  final HaidSummary summary;
  final bool enabled;
  final bool quranNoticeEnabled;
  final bool remindersEnabled;
  final int periodLengthDays;
  final String? promptDismissedOn;
  final String? quranNoticeShownFor;
  final String? errorMessage;

  const HaidState({
    this.status = HaidStatus.initial,
    this.periods = const [],
    this.summary = HaidSummary.empty,
    this.enabled = false,
    this.quranNoticeEnabled = true,
    this.remindersEnabled = false,
    this.periodLengthDays = 7,
    this.promptDismissedOn,
    this.quranNoticeShownFor,
    this.errorMessage,
  });

  HaidState copyWith({
    HaidStatus? status,
    List<HaidPeriod>? periods,
    HaidSummary? summary,
    bool? enabled,
    bool? quranNoticeEnabled,
    bool? remindersEnabled,
    int? periodLengthDays,
    Object? promptDismissedOn = _unset,
    Object? quranNoticeShownFor = _unset,
    Object? errorMessage = _unset,
  }) {
    return HaidState(
      status: status ?? this.status,
      periods: periods ?? this.periods,
      summary: summary ?? this.summary,
      enabled: enabled ?? this.enabled,
      quranNoticeEnabled: quranNoticeEnabled ?? this.quranNoticeEnabled,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      periodLengthDays: periodLengthDays ?? this.periodLengthDays,
      promptDismissedOn: identical(promptDismissedOn, _unset)
          ? this.promptDismissedOn
          : promptDismissedOn as String?,
      quranNoticeShownFor: identical(quranNoticeShownFor, _unset)
          ? this.quranNoticeShownFor
          : quranNoticeShownFor as String?,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }

  bool get isLoading => status == HaidStatus.loading;
  bool get hasError => errorMessage != null;
  bool get isReady => status == HaidStatus.ready;

  HaidPeriod? get activePeriod {
    for (final period in periods) {
      if (period.endedOn == null) return period;
    }
    return null;
  }

  bool get isActive => enabled && activePeriod != null;
  DateTime? get activeStart => activePeriod?.startedOn;

  int get activeDay => activeStart == null
      ? 0
      : HaidPauseCalculator.dayNumber(
          startedOn: activeStart!,
          today: DateTime.now(),
        );

  /// Perkiraan selesai H = tanggal mulai + lama haid - 1.
  DateTime? get estimatedEnd {
    final start = activeStart;
    if (start == null) return null;
    final active = activePeriod;
    if (active?.expectedEndOn != null) return active!.expectedEndOn;
    if (summary.activePeriodId != null &&
        summary.activePeriodId == active?.id &&
        summary.activeExpectedEndOn != null) {
      return summary.activeExpectedEndOn;
    }
    return HaidPauseCalculator.estimatedEnd(
      startedOn: start,
      periodLengthDays: periodLengthDays,
    );
  }

  /// Durasi aktual haid bila [endedOn] dipakai untuk menutup siklus aktif.
  int activeDurationUntil(DateTime endedOn) {
    final start = activeStart;
    if (start == null) return 0;
    return HaidPauseCalculator.actualDurationDays(
      startedOn: start,
      endedOn: endedOn,
    );
  }

  /// Siklus selesai, urut lama ke baru.
  List<HaidPeriod> get history {
    final completed = periods
        .where((period) => period.endedOn != null)
        .toList(growable: false);
    completed.sort((a, b) => a.startedOn.compareTo(b.startedOn));
    return completed;
  }

  int get averageCycleDays => summary.averageCycleDays ?? 28;

  DateTime? get predictedNextStart =>
      isActive ? null : summary.predictedStartFrom;

  int get currentCycleDay {
    if (isActive) return activeDay < 1 ? 1 : activeDay;
    final completed = history;
    if (completed.isEmpty) return 1;
    final elapsed =
        _calendarDayDiff(completed.last.startedOn, DateTime.now()) + 1;
    return elapsed < 1 ? 1 : elapsed;
  }

  int get lastPeriodDays {
    final completed = history;
    return completed.isEmpty ? 0 : completed.last.days;
  }

  int get averagePeriodDays => summary.averagePeriodDays ?? 6;

  int? get daysUntilNextStart {
    final next = predictedNextStart;
    if (next == null) return null;
    return _calendarDayDiff(DateTime.now(), next);
  }

  int get historyScaleDays {
    var maxDays = 10;
    for (final period in history) {
      if (period.days > maxDays) maxDays = period.days;
    }
    return maxDays;
  }

  bool get isPlanPaused => isActive;

  bool get isPromptDue {
    if (!enabled || isActive) return false;
    final predicted = predictedNextStart;
    if (predicted == null) return false;
    final today = DateTime.now();
    if (_calendarDayDiff(predicted, today) < 0) return false;
    return promptDismissedOn != _dateKey(today);
  }

  bool get shouldShowQuranNotice {
    final start = activeStart;
    return enabled &&
        quranNoticeEnabled &&
        isActive &&
        start != null &&
        quranNoticeShownFor != _dateKey(start);
  }

  int _calendarDayDiff(DateTime from, DateTime to) {
    final a = DateTime(from.year, from.month, from.day);
    final b = DateTime(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  List<Object?> get props => [
    status,
    periods,
    summary,
    enabled,
    quranNoticeEnabled,
    remindersEnabled,
    periodLengthDays,
    promptDismissedOn,
    quranNoticeShownFor,
    errorMessage,
  ];
}
