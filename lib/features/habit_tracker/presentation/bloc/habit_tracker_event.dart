import 'package:equatable/equatable.dart';

import '../../domain/entities/habit.dart';

abstract class HabitTrackerEvent extends Equatable {
  const HabitTrackerEvent();

  @override
  List<Object?> get props => [];
}

class LoadHabitsEvent extends HabitTrackerEvent {
  /// Kode bahasa aktif (`id`/`en`) untuk teks pengingat habit.
  final String language;

  const LoadHabitsEvent({required this.language});

  @override
  List<Object?> get props => [language];
}

class TogglePrayerEvent extends HabitTrackerEvent {
  final String prayerKey;
  final DateTime date;
  final bool done;

  const TogglePrayerEvent({
    required this.prayerKey,
    required this.date,
    required this.done,
  });

  @override
  List<Object?> get props => [prayerKey, date, done];
}

class CreateHabitEvent extends HabitTrackerEvent {
  final Habit habit;

  const CreateHabitEvent(this.habit);

  @override
  List<Object?> get props => [habit];
}

class UpdateHabitEvent extends HabitTrackerEvent {
  final Habit habit;

  const UpdateHabitEvent(this.habit);

  @override
  List<Object?> get props => [habit];
}

/// Menghapus pesan gagal dari state setelah toast ditampilkan.
class ClearHabitErrorEvent extends HabitTrackerEvent {
  const ClearHabitErrorEvent();
}

class SetHabitEntryEvent extends HabitTrackerEvent {
  final String habitId;
  final DateTime date;

  /// Nilai absolut untuk hari itu. `0` menghapus entry.
  final int value;

  const SetHabitEntryEvent({
    required this.habitId,
    required this.date,
    required this.value,
  });

  @override
  List<Object?> get props => [habitId, date, value];
}

class SetHabitPinEvent extends HabitTrackerEvent {
  final String habitId;
  final bool isPinned;

  const SetHabitPinEvent({required this.habitId, required this.isPinned});

  @override
  List<Object?> get props => [habitId, isPinned];
}

class DeleteHabitEvent extends HabitTrackerEvent {
  final String habitId;

  const DeleteHabitEvent(this.habitId);

  @override
  List<Object?> get props => [habitId];
}
