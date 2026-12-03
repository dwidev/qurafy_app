import 'package:qurafy_app/features/analytics/presentation/widgets/qurafy_consistency_calendar.dart';

import '../../domain/entities/khatam_group_analytics.dart';
import '../l10n/khatam_group_labels.dart';

/// Peta `KhatamGroupAnalytics` → data kalender konsistensi grup
/// ([QurafyConsistencyCalendar]).
///
/// Memakai ulang widget kalender personal apa adanya supaya bahasa visualnya
/// konsisten. Yang dibangun di sini hanya **isi** kalender: minggu-minggu pada
/// bulan rentang analitik, dengan tiap hari ditandai **aktif** (grup punya
/// bacaan pada hari itu) atau tidak.
///
/// Sumber hari aktif = **gabungan** dua sinyal yang saling melengkapi:
///  - [KhatamGroupAnalytics.dailyCompletion] — tanggal yang punya bacaan
///    (akurat, tapi bisa bolong di grup lama karena `readings[]` hanya cuplikan);
///  - [KhatamGroupAnalytics.progress] — hari dengan progres > 0 (menutup
///    kekosongan itu tanpa mengarang hari yang sepi).
class GroupConsistencyCalendar {
  // Nama hari kolom mengikuti kalender personal: Senin di kiri.
  static const List<String> dayHeaders = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

  /// Bulan yang ditampilkan: bulan dari `rangeStart` (awal rentang analitik).
  static DateTime monthOf(KhatamGroupAnalytics analytics) {
    final start = analytics.rangeStart;
    return DateTime(start.year, start.month);
  }

  /// Judul bulan, mis. "September 2026".
  static String monthTitle(
    AppLocalizations l10n,
    KhatamGroupAnalytics analytics,
  ) {
    final m = monthOf(analytics);
    return '${khatamGroupMonthName(l10n, m)} ${m.year}';
  }

  /// Jumlah hari **aktif** (ada bacaan) dalam bulan yang ditampilkan.
  static int activeDaysInMonth(KhatamGroupAnalytics analytics) {
    final m = monthOf(analytics);
    final active = _activeDates(analytics);
    return active.where((d) => d.year == m.year && d.month == m.month).length;
  }

  /// Penyebut badge: jumlah hari **yang sudah terjadi** dalam bulan yang
  /// ditampilkan. Untuk bulan lampau = seluruh hari bulan itu; untuk bulan
  /// berjalan = sampai hari ini. Supaya "11 / 13 Hari Tilawah" jujur, bukan
  /// "11 / 31" yang terkesan buruk padahal bulan belum lewat.
  static int daysElapsed(KhatamGroupAnalytics analytics) {
    final m = monthOf(analytics);
    final now = DateTime.now();
    final daysInMonth = DateTime(m.year, m.month + 1, 0).day;

    if (m.year == now.year && m.month == now.month) return now.day;
    if (m.isAfter(DateTime(now.year, now.month))) return 0;
    return daysInMonth;
  }

  /// Minggu-minggu (masing-masing tepat 7 [CalendarDayData]) untuk bulan
  /// rentang analitik, siap diberikan ke [QurafyConsistencyCalendar].
  ///
  /// Memakai [buildCalendarWeeks] bersama (juga dipakai kalender personal),
  /// jadi aturan kolom & padding cuma ada di satu tempat.
  static List<List<CalendarDayData>> weeks(KhatamGroupAnalytics analytics) {
    final month = monthOf(analytics);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final active = _activeDates(analytics);

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    final days = <CalendarDayData>[];
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(month.year, month.month, d);
      final isToday =
          date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
      final hasActivity = active.contains(date);

      final CalendarDayState state;
      if (isToday) {
        state = CalendarDayState.today;
      } else if (date.isAfter(today)) {
        state = CalendarDayState.upcoming;
      } else if (hasActivity) {
        state = CalendarDayState.completed;
      } else {
        state = CalendarDayState.missed;
      }

      days.add(
        CalendarDayData(
          dayNumber: d,
          date: date,
          state: state,
          hasActivity: hasActivity,
        ),
      );
    }

    return buildCalendarWeeks(
      month: month,
      days: days,
      leadingBlanks: leadingBlanksForMondayStart(month),
    );
  }

  /// Himpunan tanggal (tengah malam) yang grup punya bacaan.
  static Set<DateTime> _activeDates(KhatamGroupAnalytics analytics) {
    final active = <DateTime>{};

    DateTime midnight(DateTime d) => DateTime(d.year, d.month, d.day);

    for (final point in analytics.progress) {
      if (point.percent > 0) active.add(midnight(point.date));
    }
    for (final day in analytics.dailyCompletion) {
      active.add(midnight(day.date));
    }
    return active;
  }

  /// Minggu-minggu (masing-masing 7 [CalendarDayData]) dari kalender **server**
  /// ([KhatamGroupCalendar], §3.20.14), siap untuk [QurafyConsistencyCalendar].
  ///
  /// Memetakan status wire (`completed|today|missed|upcoming`) ke
  /// [CalendarDayState]; hari aktif ditandai `hasActivity` dari
  /// [KhatamCalendarDay.isActive], dan **menit per hari** diteruskan dari
  /// `duration` server supaya tiap sel bisa menyebut berapa menit grup membaca
  /// pada hari itu — informasi yang sebelumnya dibuang menjadi boolean.
  static List<List<CalendarDayData>> weeksFromServer(
    KhatamGroupCalendar calendar,
  ) {
    final month = DateTime(calendar.year, calendar.month);

    final days = <CalendarDayData>[
      for (final day in calendar.days)
        CalendarDayData(
          dayNumber: day.dayNumber,
          date: day.date,
          state: _mapState(day.status),
          hasActivity: day.isActive,
          minutes: day.duration.minutes,
        ),
    ];

    return buildCalendarWeeks(
      month: month,
      days: days,
      leadingBlanks: leadingBlanksForMondayStart(month),
    );
  }

  static CalendarDayState _mapState(KhatamCalendarDayStatus status) {
    switch (status) {
      case KhatamCalendarDayStatus.completed:
        return CalendarDayState.completed;
      case KhatamCalendarDayStatus.today:
        return CalendarDayState.today;
      case KhatamCalendarDayStatus.missed:
        return CalendarDayState.missed;
      case KhatamCalendarDayStatus.upcoming:
        return CalendarDayState.upcoming;
    }
  }

  /// Penyebut badge untuk bulan [month]/[year] (sama dengan [daysElapsed]
  /// tetapi menerima bulan eksplisit, bukan dari [KhatamGroupAnalytics]).
  static int daysElapsedFor(int month, int year) {
    final now = DateTime.now();
    final daysInMonth = DateTime(year, month + 1, 0).day;
    if (year == now.year && month == now.month) return now.day;
    if (year > now.year || (year == now.year && month > now.month)) return 0;
    return daysInMonth;
  }
}
