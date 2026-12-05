export 'home_event.dart';
export 'home_state.dart';

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../journey/domain/usecases/get_calendar_use_cases.dart';
import '../../../khatam/domain/usecases/get_active_khatam_plan_use_case.dart';
import '../../../khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import '../../../khatam/domain/usecases/watch_plan_updated_use_case.dart';
import '../../../khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import '../../../khatam/domain/usecases/watch_session_created_use_case.dart';
import '../../../khatam/domain/entities/khatam_plan.dart';
import '../../../khatam/domain/entities/khatam_progress.dart';
import '../../../khatam/domain/entities/khatam_schedule.dart';
import '../../../khatam_group/domain/entities/khatam_group.dart';
import '../../../khatam_group/domain/usecases/get_my_group_use_case.dart';
import '../../../khatam_group/domain/usecases/watch_group_changed_use_case.dart';
import '../../../habit_tracker/domain/entities/habit.dart';
import '../../../habit_tracker/domain/entities/habit_entry_result.dart';
import '../../../habit_tracker/domain/usecases/get_habits_use_case.dart';
import '../../../habit_tracker/domain/usecases/set_habit_entry_use_case.dart';
import '../../../habit_tracker/domain/usecases/set_prayer_done_use_case.dart';
import '../../../habit_tracker/domain/usecases/sync_habit_reminders_use_case.dart';
import '../../../habit_tracker/domain/usecases/watch_habit_created_use_case.dart';
import '../../../habit_tracker/domain/usecases/watch_habit_deleted_use_case.dart';
import '../../../habit_tracker/domain/usecases/watch_habit_entry_changed_use_case.dart';
import '../../../habit_tracker/domain/usecases/watch_habit_updated_use_case.dart';
import '../../../habit_tracker/domain/usecases/watch_prayer_done_changed_use_case.dart';
import '../../../quran/domain/usecases/sync_daily_verse_widget_use_case.dart';
import 'home_event.dart';
import 'home_state.dart';

@injectable
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetActiveKhatamPlanUseCase _getActivePlan;
  final WatchScheduleCompletedUseCase _watchScheduleCompleted;
  final WatchPlanCancelledUseCase _watchPlanCancelled;
  final WatchPlanUpdatedUseCase _watchPlanUpdated;
  final WatchSessionCreatedUseCase _watchSessionCreated;

  final GetMyGroupUseCase _getMyGroup;
  final WatchGroupChangedUseCase _watchGroupChanged;
  final GetHabitsUseCase _getHabits;
  final SetPrayerDoneUseCase _setPrayerDone;
  final SetHabitEntryUseCase _setHabitEntry;
  final WatchHabitCreatedUseCase _watchHabitCreated;
  final WatchHabitEntryChangedUseCase _watchHabitEntryChanged;
  final WatchPrayerDoneChangedUseCase _watchPrayerDoneChanged;
  final WatchHabitUpdatedUseCase _watchHabitUpdated;
  final WatchHabitDeletedUseCase _watchHabitDeleted;
  final SyncHabitRemindersUseCase _syncHabitReminders;

  final GetCalendarMonthUseCase _getCalendarMonth;
  final GetCalendarDayUseCase _getCalendarDay;
  final SyncDailyVerseWidgetUseCase _syncDailyVerse;

  StreamSubscription? _scheduleSubscription;
  StreamSubscription? _planCancelledSubscription;
  StreamSubscription? _planUpdatedSubscription;
  StreamSubscription? _sessionCreatedSubscription;
  StreamSubscription? _groupChangedSubscription;
  StreamSubscription? _habitCreatedSubscription;
  StreamSubscription? _habitEntrySubscription;
  StreamSubscription? _prayerDoneSubscription;
  StreamSubscription? _habitUpdatedSubscription;
  StreamSubscription? _habitDeletedSubscription;

  HomeBloc(
    this._getActivePlan,
    this._watchScheduleCompleted,
    this._watchPlanCancelled,
    this._watchPlanUpdated,
    this._watchSessionCreated,
    this._getMyGroup,
    this._watchGroupChanged,
    this._getHabits,
    this._setPrayerDone,
    this._setHabitEntry,
    this._watchHabitCreated,
    this._watchHabitEntryChanged,
    this._watchPrayerDoneChanged,
    this._watchHabitUpdated,
    this._watchHabitDeleted,
    this._syncHabitReminders,
    this._getCalendarMonth,
    this._getCalendarDay,
    this._syncDailyVerse,
  ) : super(const HomeInitial()) {
    on<LoadHomeDataEvent>(_onLoadHomeData);
    on<HomePlanCancelledEvent>(_onHomePlanCancelled);
    on<ApplyHomeSessionCreatedEvent>(_onApplyHomeSessionCreated);
    on<RefreshHomeGroupEvent>(_onRefreshHomeGroup);
    on<RefreshHomePlanEvent>(_onRefreshHomePlan);
    on<ToggleHomePrayerEvent>(_onTogglePrayer);
    on<HabitCreatedHomeEvent>(_onHabitCreated);
    on<HabitEntryChangedHomeEvent>(_onHabitEntryChanged);
    on<PrayerDoneChangedHomeEvent>(_onPrayerDoneChanged);
    on<SetHomeHabitEntryEvent>(_onSetHabitEntry);
    on<HabitUpdatedHomeEvent>(_onHabitUpdated);
    on<HabitDeletedHomeEvent>(_onHabitDeleted);
    on<LoadHomeCalendarDayEvent>(_onLoadCalendarDay);
    on<LoadHomeCalendarMonthEvent>(_onLoadCalendarMonth);

    _scheduleSubscription = _watchScheduleCompleted().listen((_) {
      add(const RefreshHomePlanEvent());
    });

    _planCancelledSubscription = _watchPlanCancelled().listen((_) {
      add(const HomePlanCancelledEvent());
    });

    _planUpdatedSubscription = _watchPlanUpdated().listen((_) {
      add(const RefreshHomePlanEvent());
    });

    _sessionCreatedSubscription = _watchSessionCreated().listen((session) {
      add(ApplyHomeSessionCreatedEvent(session));
    });

    _groupChangedSubscription = _watchGroupChanged().listen((change) {
      add(RefreshHomeGroupEvent(change));
    });

    _habitCreatedSubscription = _watchHabitCreated().listen((habit) {
      add(HabitCreatedHomeEvent(habit));
    });

    _habitEntrySubscription = _watchHabitEntryChanged().listen((entry) {
      add(HabitEntryChangedHomeEvent(entry));
    });

    _prayerDoneSubscription = _watchPrayerDoneChanged().listen((entry) {
      add(PrayerDoneChangedHomeEvent(entry));
    });

    _habitUpdatedSubscription = _watchHabitUpdated().listen((habit) {
      add(HabitUpdatedHomeEvent(habit));
    });

    _habitDeletedSubscription = _watchHabitDeleted().listen((habitId) {
      add(HabitDeletedHomeEvent(habitId));
    });
  }

  @override
  Future<void> close() {
    _scheduleSubscription?.cancel();
    _planCancelledSubscription?.cancel();
    _planUpdatedSubscription?.cancel();
    _sessionCreatedSubscription?.cancel();
    _groupChangedSubscription?.cancel();
    _habitCreatedSubscription?.cancel();
    _habitEntrySubscription?.cancel();
    _prayerDoneSubscription?.cancel();
    _habitUpdatedSubscription?.cancel();
    _habitDeletedSubscription?.cancel();
    return super.close();
  }

  Future<KhatamGroup?> _fetchGroup() async {
    final result = await _getMyGroup(const NoParams());
    return result.getOrElse((_) => null);
  }

  void _onApplyHomeSessionCreated(
    ApplyHomeSessionCreatedEvent event,
    Emitter<HomeState> emit,
  ) {
    if (state is! HomeLoaded) return;

    final currentState = state as HomeLoaded;
    final currentSched = currentState.currentSchedule;
    if (currentSched == null || currentSched.id != event.session.scheduleId) {
      return;
    }

    emit(
      currentState.copyWith(
        currentSchedule: currentSched.applyReadingSession(event.session),
      ),
    );
  }

  void _onHomePlanCancelled(
    HomePlanCancelledEvent event,
    Emitter<HomeState> emit,
  ) {
    final current = state is HomeLoaded ? state as HomeLoaded : null;

    if (current == null || current.group == null) {
      emit(const HomeEmpty());
      return;
    }

    emit(
      HomeLoaded(
        group: current.group,
        habits: current.habits,
        calendarMonth: current.calendarMonth,
        calendarDays: current.calendarDays,
        calendarError: current.calendarError,
        isGroupLoading: current.isGroupLoading,
      ),
    );
  }

  Future<void> _onRefreshHomePlan(
    RefreshHomePlanEvent event,
    Emitter<HomeState> emit,
  ) async {
    final seed = state is HomeLoaded ? state as HomeLoaded : null;
    final knownGroup = seed?.group;
    final groupLoading = seed?.isGroupLoading ?? false;

    emit(
      HomeLoaded(
        plan: seed?.plan,
        currentSchedule: seed?.currentSchedule,
        progress: seed?.progress,
        group: knownGroup,
        habits: seed?.habits ?? const [],
        calendarMonth: seed?.calendarMonth,
        calendarDays: seed?.calendarDays ?? const {},
        calendarError: seed?.calendarError,
        isPlanLoading: true,
        isGroupLoading: groupLoading,
      ),
    );

    final result = await _getActivePlan(true);
    if (isClosed) return;

    // State bisa sudah berubah lagi saat request berjalan (mis. grup baru tiba);
    // pakai state terbaru sebagai basis agar perubahan itu tak tertimpa.
    if (state is! HomeLoaded) return;
    final latest = state as HomeLoaded;

    KhatamPlan? plan;
    KhatamSchedule? schedule;
    KhatamProgress? progress;
    String? error;
    String? errorCode;

    result.fold(
      (failure) {
        error = failure.message;
        errorCode = failure.code;
      },
      (data) {
        plan = data?.plan;
        schedule = data?.currentSchedule;
        progress = data?.progress;
      },
    );

    if (error != null) {
      emit(
        latest.copyWith(
          isPlanLoading: false,
          planError: error,
          planErrorCode: errorCode,
        ),
      );
      return;
    }

    // Plan baru kosong (mis. dibatalkan) dan juga tanpa grup: halaman benar-
    // benar kosong.
    if (plan == null && latest.group == null) {
      emit(const HomeEmpty());
      return;
    }

    emit(
      HomeLoaded(
        plan: plan,
        currentSchedule: schedule,
        progress: progress,
        group: latest.group,
        habits: latest.habits,
        calendarMonth: latest.calendarMonth,
        calendarDays: latest.calendarDays,
        calendarError: latest.calendarError,
        isPlanLoading: false,
        isGroupLoading: latest.isGroupLoading,
      ),
    );
  }

  Future<void> _onRefreshHomeGroup(
    RefreshHomeGroupEvent event,
    Emitter<HomeState> emit,
  ) async {
    // Home belum termuat (mis. pengguna membuat grup dari tab Bareng sebelum
    // dashboard pernah dibuka). Jangan memicu LoadHomeDataEvent penuh di sini:
    // itu menembak plans/habits/recap hanya karena satu event grup. Dashboard
    // akan memuat dirinya saat tab Beranda dibuka, dengan grup terbaru.
    if (state is! HomeLoaded) return;

    // Server sudah mengembalikan grup terbaru pada kebanyakan mutasi (buat,
    // gabung, ubah, mulai, pulihkan) — pakai langsung tanpa `groups/me`.
    final groupFromEvent = event.change.group;
    if (groupFromEvent != null) {
      emit((state as HomeLoaded).copyWith(group: groupFromEvent));
      return;
    }

    // Perubahan tanpa grup (keluar/hapus) atau sekadar progres kolektif:
    // ambil ulang dari server untuk tahu keadaan sebenarnya.
    final group = await _fetchGroup();
    if (isClosed) return;
    if (state is! HomeLoaded) return;

    emit(
      (state as HomeLoaded).copyWith(group: group, clearGroup: group == null),
    );
  }

  Future<void> _onTogglePrayer(
    ToggleHomePrayerEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state is! HomeLoaded) return;

    final result = await _setPrayerDone(
      SetPrayerDoneParams(
        prayerKey: event.prayerKey,
        date: event.date,
        done: event.done,
      ),
    );
    if (isClosed) return;
    if (state is! HomeLoaded) return;

    result.fold((_) {}, (entry) {
      final latest = state as HomeLoaded;
      final updated = [
        for (final habit in latest.habits)
          if (habit.isPrayer && habit.id == entry.prayerKey)
            _applyPrayerDone(habit, entry.done, entry.date)
          else
            habit,
      ];
      emit(latest.copyWith(habits: updated));
    });
  }

  Habit _applyPrayerDone(Habit habit, bool done, String date) {
    final dates = {...habit.completedDates};
    if (done) {
      dates.add(date);
    } else {
      dates.remove(date);
    }
    return habit.copyWith(doneToday: done, completedDates: dates);
  }

  void _onHabitCreated(HabitCreatedHomeEvent event, Emitter<HomeState> emit) {
    if (state is! HomeLoaded) return;
    final latest = state as HomeLoaded;
    if (latest.habits.any((h) => h.id == event.habit.id)) return;

    emit(latest.copyWith(habits: [...latest.habits, event.habit]));
  }

  void _onHabitUpdated(HabitUpdatedHomeEvent event, Emitter<HomeState> emit) {
    if (state is! HomeLoaded) return;
    final latest = state as HomeLoaded;
    if (!latest.habits.any((h) => h.id == event.habit.id)) return;

    emit(
      latest.copyWith(
        habits: [
          for (final habit in latest.habits)
            if (habit.id == event.habit.id) event.habit else habit,
        ],
      ),
    );
  }

  void _onHabitDeleted(HabitDeletedHomeEvent event, Emitter<HomeState> emit) {
    if (state is! HomeLoaded) return;
    final latest = state as HomeLoaded;

    emit(
      latest.copyWith(
        habits: [
          for (final habit in latest.habits)
            if (habit.id != event.habitId) habit,
        ],
      ),
    );
  }

  /// Muat penanda bulan berjalan untuk intip kalender. Diminta saat intip
  /// dibuka, bukan saat Home dimuat, supaya halaman utama tidak menambah satu
  /// request yang belum tentu dipakai.
  Future<void> _onLoadCalendarMonth(
    LoadHomeCalendarMonthEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state is! HomeLoaded) return;
    final latest = state as HomeLoaded;
    if (latest.calendarMonth != null) return;

    final result = await _getCalendarMonth(
      GetCalendarMonthParams(month: event.month),
    );
    if (isClosed) return;
    if (state is! HomeLoaded) return;

    result.fold(
      (_) {},
      (month) => emit((state as HomeLoaded).copyWith(calendarMonth: month)),
    );
  }

  /// Muat agenda satu tanggal untuk intip kalender. Hasil disimpan per tanggal
  /// agar pindah-pindah hari tidak memanggil API berulang.
  Future<void> _onLoadCalendarDay(
    LoadHomeCalendarDayEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state is! HomeLoaded) return;
    final latest = state as HomeLoaded;
    if (latest.calendarDays.containsKey(event.date)) return;

    emit(latest.copyWith(isCalendarLoading: true, clearCalendarError: true));

    final result = await _getCalendarDay(GetCalendarDayParams(event.date));
    if (isClosed) return;
    if (state is! HomeLoaded) return;

    final current = state as HomeLoaded;
    result.fold(
      (failure) => emit(
        current.copyWith(
          isCalendarLoading: false,
          calendarError: failure.message,
          calendarErrorCode: failure.code,
        ),
      ),
      (day) => emit(
        current.copyWith(
          calendarDays: {...current.calendarDays, event.date: day},
          isCalendarLoading: false,
          clearCalendarError: true,
        ),
      ),
    );
  }

  void _onHabitEntryChanged(
    HabitEntryChangedHomeEvent event,
    Emitter<HomeState> emit,
  ) {
    if (state is! HomeLoaded) return;
    final latest = state as HomeLoaded;
    if (!latest.habits.any((h) => h.id == event.entry.id)) return;

    emit(
      latest.copyWith(
        habits: [
          for (final habit in latest.habits)
            if (habit.id == event.entry.id)
              _applyEntryChange(habit, event.entry)
            else
              habit,
        ],
      ),
    );
  }

  void _onPrayerDoneChanged(
    PrayerDoneChangedHomeEvent event,
    Emitter<HomeState> emit,
  ) {
    if (state is! HomeLoaded) return;
    final latest = state as HomeLoaded;
    final entry = event.entry;
    if (!latest.habits.any((h) => h.isPrayer && h.id == entry.prayerKey)) {
      return;
    }

    emit(
      latest.copyWith(
        habits: [
          for (final habit in latest.habits)
            if (habit.isPrayer && habit.id == entry.prayerKey)
              _applyPrayerDone(habit, entry.done, entry.date)
            else
              habit,
        ],
      ),
    );
  }

  Future<void> _onSetHabitEntry(
    SetHomeHabitEntryEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state is! HomeLoaded) return;

    final result = await _setHabitEntry(
      SetHabitEntryParams(
        habitId: event.habitId,
        date: event.date,
        value: event.value,
      ),
    );
    if (isClosed) return;
    if (state is! HomeLoaded) return;

    result.fold((_) {}, (entry) {
      final latest = state as HomeLoaded;
      emit(
        latest.copyWith(
          habits: [
            for (final habit in latest.habits)
              if (habit.id == entry.id)
                _applyEntryChange(habit, entry)
              else
                habit,
          ],
        ),
      );
    });
  }

  Habit _applyEntryChange(Habit habit, HabitEntryResult entry) {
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

  Future<void> _onLoadHomeData(
    LoadHomeDataEvent event,
    Emitter<HomeState> emit,
  ) async {
    final seed = state is HomeLoaded ? state as HomeLoaded : null;
    final language = event.language;

    if (seed == null) {
      emit(const HomeLoading());
    }

    unawaited(_syncDailyVerse(const NoParams()));

    var planLoading = true;
    var groupLoading = true;

    KhatamPlan? plan = seed?.plan;
    KhatamSchedule? currentSchedule = seed?.currentSchedule;
    KhatamProgress? progress = seed?.progress;
    KhatamGroup? group = seed?.group;
    List<Habit> habits = seed?.habits ?? const [];

    var planResolvedToEmpty = false;
    String? planError;
    String? planErrorCode;
    String? groupError;
    String? groupErrorCode;

    void publish() {
      final resolvedEmpty =
          planResolvedToEmpty &&
          group == null &&
          !groupLoading &&
          planError == null &&
          groupError == null;

      final next = resolvedEmpty
          ? const HomeEmpty()
          : HomeLoaded(
              plan: plan,
              currentSchedule: currentSchedule,
              progress: progress,
              group: group,
              habits: habits,
              isPlanLoading: planLoading,
              isGroupLoading: groupLoading,
              planError: planError,
              planErrorCode: planErrorCode,
              groupError: groupError,
              groupErrorCode: groupErrorCode,
            );

      if (next == state) return;
      emit(next);
    }

    // Saat memuat ulang atas konten lama, tandai keduanya sedang dimuat lebih
    // dulu agar kerangka bagian muncul segera — bukan menunggu salah satu
    // request selesai.
    if (seed != null) publish();

    final planFuture = () async {
      final result = await _getActivePlan(event.forceRefresh);
      if (isClosed) return;

      result.fold(
        (failure) {
          planError = failure.message;
          planErrorCode = failure.code;
        },
        (data) {
          if (data == null) {
            planResolvedToEmpty = true;
          } else {
            plan = data.plan;
            currentSchedule = data.currentSchedule;
            progress = data.progress;
          }
        },
      );

      planLoading = false;
      if (isClosed) return;

      publish();
    }();

    final groupFuture = () async {
      final result = await _getMyGroup(const NoParams());
      if (isClosed) return;

      result.fold(
        (failure) {
          groupError = failure.message;
          groupErrorCode = failure.code;
        },
        (data) {
          group = data;
          groupError = null;
          groupErrorCode = null;
        },
      );
      groupLoading = false;
      if (isClosed) return;

      publish();
    }();

    final habitsFuture = () async {
      final result = await _getHabits(const GetHabitsParams());
      if (isClosed) return;

      // Kegagalan habit tidak boleh menjatuhkan seluruh Home: kartu habit
      // cukup kosong, plan dan grup tetap tampil.
      result.fold((_) {}, (data) {
        habits = [...data.prayers.items, ...data.habits];
        unawaited(
          _syncHabitReminders(
            SyncHabitRemindersParams(
              habits: data.habits,
              now: DateTime.now(),
              language: language,
            ),
          ),
        );
      });
      if (isClosed) return;

      publish();
    }();

    await Future.wait([planFuture, groupFuture, habitsFuture]);
  }
}
