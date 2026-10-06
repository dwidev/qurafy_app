export 'group_detail_event.dart';
export 'group_detail_state.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/network/error/failures.dart';
import '../../../domain/repositories/khatam_group_repository.dart';
import '../../../domain/usecases/delete_group_use_case.dart';
import '../../../domain/usecases/get_group_detail_use_case.dart';
import '../../../domain/usecases/restore_group_use_case.dart';
import '../../../domain/usecases/set_group_consent_use_case.dart';
import '../../../domain/usecases/start_group_use_case.dart';
import '../../../domain/usecases/take_relay_slot_use_case.dart';
import '../../../domain/usecases/update_group_use_case.dart';
import 'group_detail_event.dart';
import 'group_detail_state.dart';

/// BLoC Detail grup (Estafet) — dipakai Detail, lobby, pengaturan, privasi.
///
/// **Tidak menyentuh undangan.** Status/kode undangan adalah urusan
/// [ManageInviteBloc] (layar "Undang anggota" & ruang tunggu); memuatnya di sini
/// hanya menambah satu panggilan jaringan di jalur Detail yang seharusnya
/// ringan. Detail cukup menampilkan grup, anggota, dan papan giliran.
@injectable
class GroupDetailBloc extends Bloc<GroupDetailEvent, GroupDetailState> {
  final String groupId;
  final GetGroupDetailUseCase _getGroupDetail;
  final StartGroupUseCase _startGroup;
  final TakeRelaySlotUseCase _takeRelaySlot;
  final UpdateGroupUseCase _updateGroup;
  final SetGroupConsentUseCase _setGroupConsent;
  final RestoreGroupUseCase _restoreGroup;
  final DeleteGroupUseCase _deleteGroup;

  GroupDetailBloc(
    @factoryParam String param1,
    this._getGroupDetail,
    this._startGroup,
    this._takeRelaySlot,
    this._updateGroup,
    this._setGroupConsent,
    this._restoreGroup,
    this._deleteGroup,
  ) : groupId = param1,
      super(const GroupDetailState()) {
    on<LoadGroupDetail>(_onLoad);
    on<RefreshGroupDetail>(_onRefresh);
    on<StartGroup>(_onStart);
    on<TakeRelaySlotEvent>(_onTakeRelaySlot);
    on<RenameGroup>(_onRename);
    on<ChangeTargetDate>(_onChangeTargetDate);
    on<SetConsent>(_onSetConsent);
    on<RestoreGroup>(_onRestore);
    on<DeleteGroup>(_onDelete);
    on<ClearGroupDetailMessage>(_onClearMessage);
  }

  Future<void> _onLoad(
    LoadGroupDetail event,
    Emitter<GroupDetailState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    await _fetch(emit);
  }

  Future<void> _onRefresh(
    RefreshGroupDetail event,
    Emitter<GroupDetailState> emit,
  ) async {
    await _fetch(emit);
  }

  Future<void> _fetch(Emitter<GroupDetailState> emit) async {
    final result = await _getGroupDetail(groupId);
    switch (result) {
      case Left(value: final failure):
        emit(
          state.copyWith(
            isLoading: false,
            error: failure.message,
            errorCode: failure.code,
          ),
        );
      case Right(value: final detail):
        emit(
          state.copyWith(
            isLoading: false,
            group: detail.group,
            members: detail.members,
            relaySlots: detail.relaySlots,
            openRelaySlots: detail.openRelaySlots,
            openRelayCount: detail.openRelayCount,
            clearError: true,
          ),
        );
    }
  }

  Future<void> _onStart(
    StartGroup event,
    Emitter<GroupDetailState> emit,
  ) async {
    emit(state.copyWith(isActionInProgress: true, clearError: true));
    final result = await _startGroup(groupId);
    await result.fold((failure) async => _emitFailure(emit, failure), (
      group,
    ) async {
      emit(state.copyWith(group: group, isActionInProgress: false));
      await _fetch(emit);
    });
  }

  Future<void> _onTakeRelaySlot(
    TakeRelaySlotEvent event,
    Emitter<GroupDetailState> emit,
  ) async {
    final result = await _takeRelaySlot(
      TakeRelaySlotParams(groupId: groupId, slotId: event.slotId),
    );
    await result.fold(
      (failure) async {
        if (_isAlreadyTaken(failure)) {
          // Porsi sudah dipegang orang lain — reload + pesan netral, bukan galat.
          await _fetch(emit);
          emit(state.copyWith(message: 'Giliran diambil. Sekarang milikmu.'));
        } else {
          _emitFailure(emit, failure);
        }
      },
      (_) async {
        await _fetch(emit);
        emit(state.copyWith(message: 'Giliran diambil. Sekarang milikmu.'));
      },
    );
  }

  Future<void> _onRename(
    RenameGroup event,
    Emitter<GroupDetailState> emit,
  ) async {
    final name = event.name.trim();
    if (name.isEmpty) return;
    final result = await _updateGroup(
      UpdateGroupParams(groupId: groupId, name: name),
    );
    result.fold((failure) => _emitFailure(emit, failure), (group) {
      emit(state.copyWith(group: group));
    });
  }

  Future<void> _onChangeTargetDate(
    ChangeTargetDate event,
    Emitter<GroupDetailState> emit,
  ) async {
    final result = await _updateGroup(
      UpdateGroupParams(groupId: groupId, targetDate: event.targetDate),
    );
    result.fold((failure) => _emitFailure(emit, failure), (group) {
      emit(state.copyWith(group: group));
    });
  }

  Future<void> _onSetConsent(
    SetConsent event,
    Emitter<GroupDetailState> emit,
  ) async {
    final previous = state.visibilityOn;
    emit(state.copyWith(visibilityOn: event.visibilityOn));
    final result = await _setGroupConsent(
      SetGroupConsentParams(groupId: groupId, visibilityOn: event.visibilityOn),
    );
    result.fold((failure) {
      // Kembalikan sakelar ke keadaan sebelumnya agar UI jujur.
      emit(
        state.copyWith(
          visibilityOn: previous,
          error: failure.message,
          errorCode: failure.code,
        ),
      );
    }, (value) => emit(state.copyWith(visibilityOn: value)));
  }

  Future<void> _onRestore(
    RestoreGroup event,
    Emitter<GroupDetailState> emit,
  ) async {
    final result = await _restoreGroup(groupId);
    result.fold((failure) => _emitFailure(emit, failure), (group) {
      emit(state.copyWith(group: group));
    });
  }

  Future<void> _onDelete(
    DeleteGroup event,
    Emitter<GroupDetailState> emit,
  ) async {
    emit(state.copyWith(isActionInProgress: true, clearError: true));
    final result = await _deleteGroup(groupId);
    result.fold((failure) => _emitFailure(emit, failure), (_) {
      emit(
        state.copyWith(
          isActionInProgress: false,
          deleted: true,
          message: 'Grup dihapus permanen.',
        ),
      );
    });
  }

  void _onClearMessage(
    ClearGroupDetailMessage event,
    Emitter<GroupDetailState> emit,
  ) {
    if (state.message != null) {
      emit(state.copyWith(clearMessage: true));
    }
  }

  void _emitFailure(Emitter<GroupDetailState> emit, Failure failure) {
    emit(
      state.copyWith(
        isActionInProgress: false,
        error: failure.message,
        errorCode: failure.code,
      ),
    );
  }

  bool _isAlreadyTaken(Failure failure) =>
      failure is ServerFailure && failure.code == 'RELAY_SLOT_ALREADY_TAKEN';
}
