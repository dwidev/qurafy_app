export 'my_group_event.dart';
export 'my_group_state.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/entities/group_gone.dart';
import '../../../domain/entities/khatam_group.dart';
import '../../../domain/repositories/khatam_group_repository.dart';
import '../../../domain/usecases/create_group_use_case.dart';
import '../../../domain/usecases/get_my_group_use_case.dart';
import '../../../domain/usecases/join_group_use_case.dart';
import '../../../domain/usecases/leave_group_use_case.dart';
import 'my_group_event.dart';
import 'my_group_state.dart';
import '../../l10n/khatam_group_labels.dart';

/// BLoC tab "Bareng": satu grup milik pengguna (atau kosong).
///
/// Satu pengguna = satu grup aktif, jadi state-nya satu objek atau `null`.
@injectable
class MyGroupBloc extends Bloc<MyGroupEvent, MyGroupState> {
  final GetMyGroupUseCase _getMyGroup;
  final CreateGroupUseCase _createGroup;
  final JoinGroupUseCase _joinGroup;
  final LeaveGroupUseCase _leaveGroup;

  MyGroupBloc(
    this._getMyGroup,
    this._createGroup,
    this._joinGroup,
    this._leaveGroup,
  ) : super(const MyGroupLoading()) {
    on<LoadMyGroup>(_onLoad);
    on<RefreshMyGroup>(_onRefresh);
    on<CreateGroupEvent>(_onCreate);
    on<SeedMyGroup>(_onSeed);
    on<JoinGroupEvent>(_onJoin);
    on<LeaveGroupEvent>(_onLeave);
    on<ClearMyGroupMessage>(_onClearMessage);
  }

  Future<void> _onLoad(LoadMyGroup event, Emitter<MyGroupState> emit) async {
    emit(const MyGroupLoading());
    final result = await _getMyGroup(const NoParams());
    result.fold(
      (failure) =>
          emit(MyGroupFailure(message: failure.message, code: failure.code)),
      (group) => emit(
        group == null ? const MyGroupEmpty() : MyGroupLoaded(group: group),
      ),
    );
  }

  Future<void> _onRefresh(
    RefreshMyGroup event,
    Emitter<MyGroupState> emit,
  ) async {
    try {
      final result = await _getMyGroup(const NoParams());
      result.fold(
        (failure) {
          if (isGroupGoneCode(failure.code)) {
            emit(const MyGroupEmpty());
            return;
          }

          emit(
            MyGroupFailure(
              message: failure.message,
              code: failure.code,
              group: _currentGroup(),
            ),
          );
        },
        (group) => emit(
          group == null ? const MyGroupEmpty() : MyGroupLoaded(group: group),
        ),
      );
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
  }

  Future<void> _onCreate(
    CreateGroupEvent event,
    Emitter<MyGroupState> emit,
  ) async {
    final result = await _createGroup(
      CreateGroupParams(
        name: event.name,
        targetDate: event.targetDate,
        timezone: event.timezone,
        inviteUserIds: event.inviteUserIds,
        startDate: event.startDate,
        autoJoin: event.autoJoin,
        startJuz: event.startJuz,
        startSurah: event.startSurah,
      ),
    );
    result.fold(
      (failure) =>
          emit(MyGroupFailure(message: failure.message, code: failure.code)),
      (group) => emit(MyGroupLoaded(group: group)),
    );
  }

  void _onSeed(SeedMyGroup event, Emitter<MyGroupState> emit) {
    emit(MyGroupLoaded(group: event.group, message: event.message));
  }

  Future<void> _onJoin(JoinGroupEvent event, Emitter<MyGroupState> emit) async {
    emit(const MyGroupLoading());
    final result = await _joinGroup(
      JoinGroupParams(
        code: event.code,
        personalPlanAction: event.personalPlanAction.wireValue,
      ),
    );
    result.fold(
      (failure) =>
          emit(MyGroupFailure(message: failure.message, code: failure.code)),
      (joined) => emit(
        MyGroupLoaded(
          group: joined.group,
          // Snackbar netral tanpa push bila pembagian porsi dihitung ulang.
          message: joined.portionsRecalculated
              ? KhatamGroupMessage.portionsRecalculated
              : null,
        ),
      ),
    );
  }

  Future<void> _onLeave(
    LeaveGroupEvent event,
    Emitter<MyGroupState> emit,
  ) async {
    final group = _currentGroup();
    if (group == null) {
      emit(const MyGroupEmpty());
      return;
    }
    final result = await _leaveGroup(group.id);
    result.fold(
      (failure) => emit(
        MyGroupFailure(
          message: failure.message,
          code: failure.code,
          group: group,
        ),
      ),
      (_) => emit(const MyGroupEmpty()),
    );
  }

  void _onClearMessage(ClearMyGroupMessage event, Emitter<MyGroupState> emit) {
    final current = state;
    if (current is MyGroupLoaded && current.message != null) {
      emit(current.copyWith(clearMessage: true));
    }
  }

  KhatamGroup? _currentGroup() {
    final current = state;
    if (current is MyGroupLoaded) return current.group;
    if (current is MyGroupFailure) return current.group;
    return null;
  }
}
