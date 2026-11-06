import 'package:equatable/equatable.dart';

import 'habit.dart';

/// Checklist sholat fardhu satu hari (`docs/api-contract.md` §12.1 `prayers`).
///
/// Server tidak mengirim sholat sebagai habit — katalog tetap 5 key selalu ada.
/// [items] sudah dipetakan ke [Habit] dengan `isPrayer: true` agar widget
/// `PrayerChecklist` yang sudah ada tetap dipakai.
class PrayerChecklist extends Equatable {
  final String date;
  final int total;
  final int doneCount;
  final List<Habit> items;

  const PrayerChecklist({
    required this.date,
    required this.total,
    required this.doneCount,
    required this.items,
  });

  static const empty = PrayerChecklist(
    date: '',
    total: 5,
    doneCount: 0,
    items: [],
  );

  @override
  List<Object?> get props => [date, total, doneCount, items];
}

/// Satu response `GET /api/v1/habits`: checklist sholat hari ini + daftar habit.
class HabitDay extends Equatable {
  final PrayerChecklist prayers;
  final List<Habit> habits;

  const HabitDay({required this.prayers, required this.habits});

  bool get isEmpty => habits.isEmpty && prayers.items.isEmpty;

  @override
  List<Object?> get props => [prayers, habits];
}
