export 'group_rotation_board_event.dart';
export 'group_rotation_board_state.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/network/error/failures.dart';
import '../../../domain/services/relay_slot_take_notifier.dart';
import '../../../domain/usecases/get_group_relay_slots_use_case.dart';
import '../../../domain/usecases/take_relay_slot_use_case.dart';
import 'group_rotation_board_event.dart';
import 'group_rotation_board_state.dart';

/// BLoC papan giliran penuh (berpaginasi) — satu grup.
@injectable
class GroupRotationBoardBloc
    extends Bloc<GroupRotationBoardEvent, GroupRotationBoardState> {
  static const int _pageSize = 20;

  final String groupId;
  final GetGroupRelaySlotsUseCase _getRelaySlots;
  final TakeRelaySlotUseCase _takeRelaySlot;
  final RelaySlotTakeNotifier _takeNotifier;

  GroupRotationBoardBloc(
    @factoryParam String param1,
    this._getRelaySlots,
    this._takeRelaySlot,
    this._takeNotifier,
  ) : groupId = param1,
      super(const GroupRotationBoardState()) {
    on<LoadRelaySlots>(_onLoad);
    on<LoadMoreRelaySlots>(_onLoadMore);
    on<TakeRelaySlotFromBoard>(_onTake);
    on<ClearBoardMessage>(_onClearMessage);
  }

  Future<void> _onLoad(
    LoadRelaySlots event,
    Emitter<GroupRotationBoardState> emit,
  ) async {
    emit(
      state.copyWith(
        isLoading: true,
        status: event.status,
        date: event.date,
        clearDate: event.date == null,
        clearError: true,
      ),
    );

    final result = await _getRelaySlots(
      GetGroupRelaySlotsParams(
        groupId: groupId,
        page: 1,
        limit: _pageSize,
        status: event.status,
        date: event.date,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoading: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (page) => emit(
        state.copyWith(
          isLoading: false,
          slots: page.slots,
          page: page.page,
          totalPages: page.totalPages,
          hasNextPage: page.hasNextPage,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onLoadMore(
    LoadMoreRelaySlots event,
    Emitter<GroupRotationBoardState> emit,
  ) async {
    if (!state.hasNextPage || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true));

    final result = await _getRelaySlots(
      GetGroupRelaySlotsParams(
        groupId: groupId,
        page: state.page + 1,
        limit: _pageSize,
        status: state.status,
        date: state.date,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoadingMore: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (page) => emit(
        state.copyWith(
          isLoadingMore: false,
          slots: [...state.slots, ...page.slots],
          page: page.page,
          totalPages: page.totalPages,
          hasNextPage: page.hasNextPage,
        ),
      ),
    );
  }

  Future<void> _onTake(
    TakeRelaySlotFromBoard event,
    Emitter<GroupRotationBoardState> emit,
  ) async {
    final result = await _takeRelaySlot(
      TakeRelaySlotParams(groupId: groupId, slotId: event.slotId),
    );
    await result.fold(
      (failure) async {
        if (failure is ServerFailure &&
            failure.code == 'RELAY_SLOT_ALREADY_TAKEN') {
          // Porsi sudah dipegang orang lain — reload papan + pesan netral.
          // Porsi ini juga bukan lagi terbuka, jadi kabarkan agar layar lain
          // membuangnya dari "Bagian terbuka".
          _takeNotifier.announceTaken(groupId: groupId, slotId: event.slotId);
          add(LoadRelaySlots(status: state.status, date: state.date));
          emit(state.copyWith(message: 'Giliran diambil. Sekarang milikmu.'));
        } else {
          emit(state.copyWith(error: failure.message, errorCode: failure.code));
        }
      },
      (_) async {
        // Sukses diambil pemanggil → kabarkan agar Detail membuang porsinya
        // tanpa memanggil ulang API.
        _takeNotifier.announceTaken(groupId: groupId, slotId: event.slotId);
        add(LoadRelaySlots(status: state.status, date: state.date));
        emit(state.copyWith(message: 'Giliran diambil. Sekarang milikmu.'));
      },
    );
  }

  void _onClearMessage(
    ClearBoardMessage event,
    Emitter<GroupRotationBoardState> emit,
  ) {
    if (state.message != null) {
      emit(state.copyWith(clearMessage: true));
    }
  }
}
