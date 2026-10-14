import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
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

  StreamSubscription? _scheduleSubscription;
  StreamSubscription? _planCancelledSubscription;
  StreamSubscription? _planUpdatedSubscription;
  StreamSubscription? _sessionCreatedSubscription;
  StreamSubscription? _groupChangedSubscription;

  HomeBloc(
    this._getActivePlan,
    this._watchScheduleCompleted,
    this._watchPlanCancelled,
    this._watchPlanUpdated,
    this._watchSessionCreated,
    this._getMyGroup,
    this._watchGroupChanged,
  ) : super(const HomeInitial()) {
    on<LoadHomeDataEvent>(_onLoadHomeData);
    on<HomePlanCancelledEvent>(_onHomePlanCancelled);
    on<ApplyHomeSessionCreatedEvent>(_onApplyHomeSessionCreated);
    on<RefreshHomeGroupEvent>(_onRefreshHomeGroup);
    on<RefreshHomePlanEvent>(_onRefreshHomePlan);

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
  }

  @override
  Future<void> close() {
    _scheduleSubscription?.cancel();
    _planCancelledSubscription?.cancel();
    _planUpdatedSubscription?.cancel();
    _sessionCreatedSubscription?.cancel();
    _groupChangedSubscription?.cancel();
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
      HomeLoaded(group: current.group, isGroupLoading: current.isGroupLoading),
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

    result.fold((failure) => error = failure.message, (data) {
      plan = data?.plan;
      schedule = data?.currentSchedule;
      progress = data?.progress;
    });

    if (error != null) {
      emit(HomeError(error!));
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
        isPlanLoading: false,
        isGroupLoading: latest.isGroupLoading,
      ),
    );
  }

  Future<void> _onRefreshHomeGroup(
    RefreshHomeGroupEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state is! HomeLoaded) {
      add(const LoadHomeDataEvent());
      return;
    }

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

  Future<void> _onLoadHomeData(
    LoadHomeDataEvent event,
    Emitter<HomeState> emit,
  ) async {
    final seed = state is HomeLoaded ? state as HomeLoaded : null;

    if (seed == null) {
      emit(const HomeLoading());
    }

    var planLoading = true;
    var groupLoading = true;

    KhatamPlan? plan = seed?.plan;
    KhatamSchedule? currentSchedule = seed?.currentSchedule;
    KhatamProgress? progress = seed?.progress;
    KhatamGroup? group = seed?.group;

    var planResolvedToEmpty = false;
    String? planError;

    void publish() {
      final resolvedEmpty =
          planResolvedToEmpty && group == null && !groupLoading;

      final next = planError != null
          ? HomeError(planError!)
          : resolvedEmpty
          ? const HomeEmpty()
          : HomeLoaded(
              plan: plan,
              currentSchedule: currentSchedule,
              progress: progress,
              group: group,
              isPlanLoading: planLoading,
              isGroupLoading: groupLoading,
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

      result.fold((failure) => planError = failure.message, (data) {
        if (data == null) {
          planResolvedToEmpty = true;
        } else {
          plan = data.plan;
          currentSchedule = data.currentSchedule;
          progress = data.progress;
        }
      });

      planLoading = false;
      if (isClosed) return;

      publish();
    }();

    final groupFuture = () async {
      final result = await _getMyGroup(const NoParams());
      if (isClosed) return;

      group = result.getOrElse((_) => null);
      groupLoading = false;
      if (isClosed) return;

      publish();
    }();

    await Future.wait([planFuture, groupFuture]);
  }
}
