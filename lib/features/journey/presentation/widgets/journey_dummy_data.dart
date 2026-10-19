import '../../../analytics/presentation/widgets/qurafy_consistency_calendar.dart';

/// Jenis jadwal yang jatuh pada suatu hari.
enum JourneyScheduleType { personal, group, habit }

/// Representasi mini satu jadwal di sel kalender.
class JourneyDayScheduleItem {
  final JourneyScheduleType type;
  final String label;
  final String category;
  final String surahAyahRange;
  final String estimatedDuration;
  final String juzLabel;
  final String portionLabel;
  final String planDayLabel;
  final String progressText;
  final bool isCompleted;
  final List<String> members;
  final int totalMembers;

  const JourneyDayScheduleItem({
    required this.type,
    required this.label,
    this.category = 'Khatam Mandiri',
    this.surahAyahRange = 'QS. Al-Baqarah: 142–176',
    this.estimatedDuration = '15 mnt',
    this.juzLabel = 'Juz 2',
    this.portionLabel = '4 Halaman (Hal. 29–32)',
    this.planDayLabel = 'Hari ke-13 dari 30',
    this.progressText = 'Target harian: 4 halaman',
    this.isCompleted = false,
    this.members = const ['Fahmi', 'Ahmad', 'Rizal', 'Umar'],
    this.totalMembers = 30,
  });
}

/// Data dummy untuk Kalender Journey.
class JourneyDummyData {
  JourneyDummyData._();

  static const List<int> _completedDays = [1, 2, 3, 5, 6, 8, 9, 11, 12, 13, 15];
  static const List<int> _missedDays = [4, 10, 16];
  static const List<int> _pausedDays = [20, 21, 22];

  /// Daftar jadwal per tanggal.
  static const Map<int, List<JourneyDayScheduleItem>> schedulesByDay = {
    1: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 1-4',
      ),
    ],
    2: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 5-8',
      ),
      JourneyDayScheduleItem(
        type: JourneyScheduleType.habit,
        label: 'Al-Waqiah',
      ),
    ],
    3: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 9-12',
      ),
    ],
    5: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 13-16',
      ),
      JourneyDayScheduleItem(
        type: JourneyScheduleType.group,
        label: 'Juz 2 Bareng',
      ),
    ],
    6: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 17-20',
      ),
    ],
    8: [
      JourneyDayScheduleItem(type: JourneyScheduleType.habit, label: 'Al-Mulk'),
    ],
    9: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 21-24',
      ),
      JourneyDayScheduleItem(
        type: JourneyScheduleType.habit,
        label: 'Tahajjud',
      ),
    ],
    11: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.group,
        label: 'Juz 3 Bareng',
      ),
    ],
    12: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 25-28',
      ),
      JourneyDayScheduleItem(
        type: JourneyScheduleType.group,
        label: 'Juz 4 Bareng',
      ),
      JourneyDayScheduleItem(
        type: JourneyScheduleType.habit,
        label: 'Al-Kahfi',
      ),
    ],
    13: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Khatam Mandiri',
        category: 'Khatam Personal',
        surahAyahRange: 'QS. Al-Baqarah: 187–202',
        estimatedDuration: '15 mnt baca',
        juzLabel: 'Juz 2',
        portionLabel: '4 Halaman (Hal. 29–32)',
        planDayLabel: 'Hari ke-13 dari 30',
        progressText: 'Target harian: 4 halaman',
        isCompleted: false,
      ),
      JourneyDayScheduleItem(
        type: JourneyScheduleType.group,
        label: 'Khatam Bareng Pejuang Quran',
        category: 'Khatam Grup',
        surahAyahRange: 'QS. Al-Hijr: 1 – An-Nahl: 128',
        estimatedDuration: '25 mnt baca',
        juzLabel: 'Juz 14',
        portionLabel: '1 Juz Penuh (20 Halaman)',
        planDayLabel: 'Bagian Anda',
        progressText: 'Target: Juz 14',
        isCompleted: false,
        members: ['Fahmi', 'Ahmad', 'Rizal', 'Umar', 'Zaid'],
        totalMembers: 30,
      ),
      JourneyDayScheduleItem(
        type: JourneyScheduleType.habit,
        label: 'Al-Waqi\'ah & Dzikir',
        category: 'Habit',
        surahAyahRange: 'QS. Al-Waqi\'ah: 1–96',
        estimatedDuration: '10 mnt baca',
        juzLabel: 'Juz 27',
        portionLabel: 'Surat Penuh (96 Ayat)',
        planDayLabel: 'Rutinitas Harian',
        progressText: 'Rutinitas Pagi / Sore',
        isCompleted: true,
      ),
    ],
    15: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 33-36',
      ),
    ],
    18: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 37-40',
      ),
      JourneyDayScheduleItem(
        type: JourneyScheduleType.group,
        label: 'Juz 5 Bareng',
      ),
    ],
    19: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 41-44',
      ),
    ],
    24: [
      JourneyDayScheduleItem(
        type: JourneyScheduleType.personal,
        label: 'Hal. 45-48',
      ),
      JourneyDayScheduleItem(type: JourneyScheduleType.habit, label: 'Al-Mulk'),
    ],
  };

  static List<JourneyDayScheduleItem> schedulesFor(int dayNumber) =>
      schedulesByDay[dayNumber] ?? const [];

  /// Status dummy satu tanggal — dipakai pintasan kalender di Home supaya
  /// warnanya sejalan dengan grid di halaman Journey, bukan punya aturan
  /// sendiri. Ikut aturan yang sama dengan [buildMonthWeeks].
  static bool isCompletedDay(int dayNumber) =>
      _completedDays.contains(dayNumber);

  static bool isMissedDay(int dayNumber) => _missedDays.contains(dayNumber);

  static bool isPausedDay(int dayNumber) => _pausedDays.contains(dayNumber);

  /// Membangun grid 7-kolom untuk satu bulan lengkap dengan tanggal dari bulan
  /// sebelum dan sesudahnya sehingga tanggal transisi tampil redup (disabled).
  static List<List<CalendarDayData>> buildMonthWeeks(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final today = DateTime.now();

    final leadingBlanks = leadingBlanksForMondayStart(firstOfMonth);
    final cells = <CalendarDayData>[];

    // Tanggal bulan sebelumnya untuk mengisi awal minggu (tampil disabled)
    for (var i = 0; i < leadingBlanks; i++) {
      final prevDate = firstOfMonth.subtract(Duration(days: leadingBlanks - i));
      cells.add(
        CalendarDayData(
          dayNumber: prevDate.day,
          date: prevDate,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
      );
    }

    // Tanggal bulan berjalan
    for (var dayNumber = 1; dayNumber <= daysInMonth; dayNumber++) {
      final date = DateTime(month.year, month.month, dayNumber);
      final isToday =
          date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;

      final CalendarDayState state;
      if (isToday) {
        state = CalendarDayState.today;
      } else if (_pausedDays.contains(dayNumber)) {
        state = CalendarDayState.paused;
      } else if (_completedDays.contains(dayNumber)) {
        state = CalendarDayState.completed;
      } else if (_missedDays.contains(dayNumber)) {
        state = CalendarDayState.missed;
      } else if (date.isAfter(today)) {
        state = CalendarDayState.upcoming;
      } else {
        state = CalendarDayState.missed;
      }

      cells.add(
        CalendarDayData(
          dayNumber: dayNumber,
          date: date,
          state: state,
          isCurrentMonth: true,
          hasActivity:
              schedulesByDay.containsKey(dayNumber) ||
              state == CalendarDayState.completed ||
              state == CalendarDayState.today,
        ),
      );
    }

    // Tanggal bulan berikutnya untuk melengkapi baris terakhir agar genap 7 kolom (tampil disabled)
    var nextOffset = 1;
    final lastOfMonth = DateTime(month.year, month.month, daysInMonth);
    while (cells.length % 7 != 0) {
      final nextDate = lastOfMonth.add(Duration(days: nextOffset));
      cells.add(
        CalendarDayData(
          dayNumber: nextDate.day,
          date: nextDate,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
      );
      nextOffset++;
    }

    final weeks = <List<CalendarDayData>>[];
    for (var i = 0; i < cells.length; i += 7) {
      weeks.add(cells.sublist(i, i + 7));
    }
    return weeks;
  }
}
