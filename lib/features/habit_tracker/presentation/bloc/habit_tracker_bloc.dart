import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../prayer_time/domain/entities/prayer_schedule.dart';
import '../../../prayer_time/domain/usecases/get_prayer_schedule_use_case.dart';
import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_day.dart';
import '../../domain/entities/habit_entry_result.dart';
import '../../domain/usecases/create_habit_use_case.dart';
import '../../domain/usecases/delete_habit_use_case.dart';
import '../../domain/usecases/get_habits_use_case.dart';
import '../../domain/usecases/save_habit_reminder_use_case.dart';
import '../../domain/usecases/set_habit_entry_use_case.dart';
import '../../domain/usecases/set_habit_pinned_use_case.dart';
import '../../domain/usecases/set_prayer_done_use_case.dart';
import '../../domain/usecases/update_habit_use_case.dart';
import 'habit_tracker_event.dart';
import 'habit_tracker_state.dart';

@injectable
class HabitTrackerBloc extends Bloc<HabitTrackerEvent, HabitTrackerState> {
  final GetHabitsUseCase _getHabits;
  final SetPrayerDoneUseCase _setPrayerDone;
  final CreateHabitUseCase _createHabit;
  final UpdateHabitUseCase _updateHabit;
  final SetHabitEntryUseCase _setHabitEntry;
  final SetHabitPinnedUseCase _setHabitPinned;
  final SaveHabitReminderUseCase _saveHabitReminder;
  final DeleteHabitUseCase _deleteHabit;
  final GetPrayerScheduleUseCase _getPrayerSchedule;

  HabitTrackerBloc(
    this._getHabits,
    this._setPrayerDone,
    this._createHabit,
    this._updateHabit,
    this._setHabitEntry,
    this._setHabitPinned,
    this._saveHabitReminder,
    this._deleteHabit,
    this._getPrayerSchedule,
  ) : super(const HabitTrackerInitial()) {
    on<LoadHabitsEvent>(_onLoad);
    on<TogglePrayerEvent>(_onTogglePrayer);
    on<CreateHabitEvent>(_onCreateHabit);
    on<UpdateHabitEvent>(_onUpdateHabit);
    on<ClearHabitErrorEvent>(_onClearHabitError);
    on<SetHabitEntryEvent>(_onSetHabitEntry);
    on<SetHabitPinEvent>(_onSetHabitPin);
    on<DeleteHabitEvent>(_onDeleteHabit);
  }

  Future<void> _onLoad(
    LoadHabitsEvent event,
    Emitter<HabitTrackerState> emit,
  ) async {
    if (state is! HabitTrackerLoaded) {
      emit(const HabitTrackerLoading());
    }

    final habitsFuture = _getHabits(const GetHabitsParams());
    final scheduleFuture = _getPrayerSchedule(const NoParams());

    final result = await habitsFuture;
    final scheduleResult = await scheduleFuture;
    if (isClosed) return;

    result.fold((failure) => emit(HabitTrackerFailure(failure.message)), (
      data,
    ) {
      final PrayerSchedule? schedule = scheduleResult.fold(
        (_) => null,
        (s) => s,
      );
      emit(HabitTrackerLoaded(_withPrayerTimes(data, schedule)));
    });
  }

  /// Mengisi jam sholat dari PrayerSchedule agar checklist bisa menonaktifkan
  /// waktu yang belum masuk.
  HabitDay _withPrayerTimes(HabitDay day, PrayerSchedule? schedule) {
    if (schedule == null) return day;

    final items = [
      for (final item in day.prayers.items)
        switch (_typeFor(item.id)) {
          final type? => item.copyWith(
            scheduleLabel: schedule.getFormattedTime(type),
            scheduledAt: schedule.getTimeFor(type),
          ),
          _ => item,
        },
    ];

    return HabitDay(
      prayers: PrayerChecklist(
        date: day.prayers.date,
        total: day.prayers.total,
        doneCount: day.prayers.doneCount,
        items: items,
      ),
      habits: day.habits,
    );
  }

  PrayerType? _typeFor(String prayerKey) => switch (prayerKey) {
    'subuh' => PrayerType.subuh,
    'dzuhur' => PrayerType.dzuhur,
    'ashar' => PrayerType.ashar,
    'maghrib' => PrayerType.maghrib,
    'isya' => PrayerType.isya,
    _ => null,
  };

  Future<void> _onTogglePrayer(
    TogglePrayerEvent event,
    Emitter<HabitTrackerState> emit,
  ) async {
    if (state is! HabitTrackerLoaded) return;
    final loaded = state as HabitTrackerLoaded;

    final result = await _setPrayerDone(
      SetPrayerDoneParams(
        prayerKey: event.prayerKey,
        date: event.date,
        done: event.done,
      ),
    );
    if (isClosed) return;

    result.fold((failure) => emit(HabitTrackerFailure(failure.message)), (
      entry,
    ) {
      final items = [
        for (final item in loaded.data.prayers.items)
          if (item.id == entry.prayerKey)
            _applyPrayer(item, entry.done, entry.date)
          else
            item,
      ];

      emit(
        HabitTrackerLoaded(
          HabitDay(
            prayers: PrayerChecklist(
              date: entry.date,
              total: entry.total,
              doneCount: entry.doneCount,
              items: items,
            ),
            habits: loaded.data.habits,
          ),
        ),
      );
    });
  }

  Habit _applyPrayer(Habit habit, bool done, String date) {
    final dates = {...habit.completedDates};
    if (done) {
      dates.add(date);
    } else {
      dates.remove(date);
    }
    return habit.copyWith(doneToday: done, completedDates: dates);
  }

  Future<void> _onCreateHabit(
    CreateHabitEvent event,
    Emitter<HabitTrackerState> emit,
  ) async {
    final result = await _createHabit(CreateHabitParams(event.habit));
    if (isClosed) return;

    result.fold(
      (failure) {
        final current = state;
        if (current is HabitTrackerLoaded) {
          emit(HabitTrackerLoaded(current.data, errorMessage: failure.message));
        } else {
          emit(HabitTrackerFailure(failure.message));
        }
      },
      (habit) {
        if (state is! HabitTrackerLoaded) return;
        final loaded = state as HabitTrackerLoaded;
        final habits = List<Habit>.of(loaded.data.habits);
        final lastPinned = habits.lastIndexWhere((h) => h.isPinned);
        habits.insert(lastPinned + 1, habit);

        emit(
          HabitTrackerLoaded(
            HabitDay(prayers: loaded.data.prayers, habits: habits),
          ),
        );
      },
    );
  }

  Future<void> _onUpdateHabit(
    UpdateHabitEvent event,
    Emitter<HabitTrackerState> emit,
  ) async {
    if (state is! HabitTrackerLoaded) return;
    final loaded = state as HabitTrackerLoaded;

    final result = await _updateHabit(UpdateHabitParams(event.habit));
    if (isClosed) return;

    final updated = result.fold<Habit?>((failure) {
      emit(HabitTrackerLoaded(loaded.data, errorMessage: failure.message));
      return null;
    }, (habit) => habit);
    if (updated == null) return;

    final reminder = event.habit.reminder;
    if (reminder != null) {
      final saved = await _saveHabitReminder(
        SaveHabitReminderParams(
          habitId: updated.id,
          enabled: reminder.enabled,
          hour: reminder.time.hour,
          minute: reminder.time.minute,
        ),
      );
      if (isClosed) return;

      final error = saved.fold<String?>(
        (failure) => failure.message,
        (_) => null,
      );
      if (error != null) {
        emit(HabitTrackerLoaded(loaded.data, errorMessage: error));
        return;
      }
    }

    final merged = updated.copyWith(reminder: reminder);
    emit(
      HabitTrackerLoaded(
        HabitDay(
          prayers: loaded.data.prayers,
          habits: [
            for (final habit in loaded.data.habits)
              if (habit.id == merged.id) merged else habit,
          ],
        ),
      ),
    );
  }

  Future<void> _onClearHabitError(
    ClearHabitErrorEvent event,
    Emitter<HabitTrackerState> emit,
  ) async {
    final current = state;
    if (current is HabitTrackerLoaded && current.errorMessage != null) {
      emit(HabitTrackerLoaded(current.data));
    }
  }

  Future<void> _onSetHabitEntry(
    SetHabitEntryEvent event,
    Emitter<HabitTrackerState> emit,
  ) async {
    if (state is! HabitTrackerLoaded) return;
    final loaded = state as HabitTrackerLoaded;

    final result = await _setHabitEntry(
      SetHabitEntryParams(
        habitId: event.habitId,
        date: event.date,
        value: event.value,
      ),
    );
    if (isClosed) return;

    result.fold((failure) => emit(HabitTrackerFailure(failure.message)), (
      entry,
    ) {
      final habits = [
        for (final habit in loaded.data.habits)
          if (habit.id == entry.id) _applyEntry(habit, entry) else habit,
      ];

      emit(
        HabitTrackerLoaded(
          HabitDay(prayers: loaded.data.prayers, habits: habits),
        ),
      );
    });
  }

  Future<void> _onSetHabitPin(
    SetHabitPinEvent event,
    Emitter<HabitTrackerState> emit,
  ) async {
    if (state is! HabitTrackerLoaded) return;
    final loaded = state as HabitTrackerLoaded;

    final result = await _setHabitPinned(
      SetHabitPinnedParams(habitId: event.habitId, isPinned: event.isPinned),
    );
    if (isClosed) return;

    result.fold((failure) => emit(HabitTrackerFailure(failure.message)), (
      updated,
    ) {
      final habits =
          [
            for (final habit in loaded.data.habits)
              if (habit.id == updated.id) updated else habit,
          ]..sort((a, b) {
            if (a.isPinned == b.isPinned) return 0;
            return a.isPinned ? -1 : 1;
          });

      emit(
        HabitTrackerLoaded(
          HabitDay(prayers: loaded.data.prayers, habits: habits),
        ),
      );
    });
  }

  Future<void> _onDeleteHabit(
    DeleteHabitEvent event,
    Emitter<HabitTrackerState> emit,
  ) async {
    if (state is! HabitTrackerLoaded) return;
    final loaded = state as HabitTrackerLoaded;

    final result = await _deleteHabit(DeleteHabitParams(event.habitId));
    if (isClosed) return;

    result.fold((failure) => emit(HabitTrackerFailure(failure.message)), (_) {
      emit(
        HabitTrackerLoaded(
          HabitDay(
            prayers: loaded.data.prayers,
            habits: [
              for (final habit in loaded.data.habits)
                if (habit.id != event.habitId) habit,
            ],
          ),
        ),
      );
    });
  }

  Habit _applyEntry(Habit habit, HabitEntryResult entry) {
    final date = entry.date;
    if (habit.mode == HabitMode.done) {
      final dates = {...habit.completedDates};
      if (entry.done) {
        dates.add(date);
      } else {
        dates.remove(date);
      }
      return habit.copyWith(
        doneToday: entry.done,
        streak: entry.streak,
        completedDates: dates,
      );
    }

    final progress = {...habit.progressPerDay};
    if (entry.value > 0) {
      progress[date] = entry.value;
    } else {
      progress.remove(date);
    }
    return habit.copyWith(
      doneToday: entry.done,
      streak: entry.streak,
      progressPerDay: progress,
    );
  }
}
