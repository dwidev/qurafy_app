import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../khatam/domain/usecases/get_active_khatam_plan_use_case.dart';
import '../../../khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import '../../../khatam/domain/usecases/watch_plan_updated_use_case.dart';
import '../../../khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import '../../../khatam/domain/usecases/watch_session_created_use_case.dart';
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

  /// Data grup Khatam Bareng diambil lewat use case milik Home sendiri — Home
  /// tidak memuat provider/bloc grup milik halaman Khatam Group, jadi kedua
  /// layar jadi konsumen independen dari kontrak data yang sama.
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

    _scheduleSubscription = _watchScheduleCompleted().listen((result) {
      add(LoadHomeDataEvent(forceRefresh: true));
    });

    _planCancelledSubscription = _watchPlanCancelled().listen((_) {
      add(const HomePlanCancelledEvent());
    });

    _planUpdatedSubscription = _watchPlanUpdated().listen((_) {
      add(const LoadHomeDataEvent(forceRefresh: false));
    });

    _sessionCreatedSubscription = _watchSessionCreated().listen((session) {
      add(ApplyHomeSessionCreatedEvent(session));
    });

    // Kabar perubahan grup dari halaman Khatam Group. Payload-nya sengaja
    // diabaikan: cukup tahu "sesuatu berubah", lalu ambil ulang bentuk terkini
    // dari server supaya kartu tidak pernah menampilkan data setengah jadi.
    _groupChangedSubscription = _watchGroupChanged().listen((_) {
      add(const RefreshHomeGroupEvent());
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

  /// Ambil grup terkini, atau `null` bila memang belum ikut grup / gagal dibaca.
  ///
  /// Kegagalan grup sengaja tidak dijadikan kegagalan Home: kartu grup cukup
  /// tampil sebagai ajakan, sementara plan dan jadwal tetap utuh. Dashboard
  /// tidak boleh kosong hanya karena satu bagian data tidak terambil.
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
    emit(const HomeEmpty());
  }

  /// Segarkan kartu grup saja — plan, jadwal, dan progres dibiarkan apa adanya
  /// agar kartu lain tidak berkedip. Saat state belum termuat, jatuhkan ke
  /// pemuatan penuh supaya grup tetap ikut terambil.
  Future<void> _onRefreshHomeGroup(
    RefreshHomeGroupEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state is! HomeLoaded) {
      add(const LoadHomeDataEvent());
      return;
    }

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
    if (state is! HomeLoaded && state is! HomeEmpty) {
      emit(const HomeLoading());
    }

    // Plan dan grup diambil bersamaan: keduanya tidak saling bergantung, jadi
    // tidak ada alasan menjalankannya berurutan dan menambah waktu tunggu.
    final planFuture = _getActivePlan(event.forceRefresh);
    final groupFuture = _getMyGroup(const NoParams());

    final group = (await groupFuture).getOrElse((_) => null);
    final result = await planFuture;

    if (isClosed) return;

    result.fold((failure) => emit(HomeError(failure.message)), (data) {
      if (data == null) {
        emit(const HomeEmpty());
      } else {
        emit(
          HomeLoaded(
            plan: data.plan,
            currentSchedule: data.currentSchedule,
            progress: data.progress,
            group: group,
          ),
        );
      }
    });
  }
}
