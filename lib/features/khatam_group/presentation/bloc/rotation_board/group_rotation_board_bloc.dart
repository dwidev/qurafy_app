export 'group_rotation_board_event.dart';
export 'group_rotation_board_state.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/network/error/failures.dart';
import '../../../domain/entities/khatam_relay_slot.dart';
import '../../../domain/services/relay_slot_take_notifier.dart';
import '../../../domain/usecases/get_group_relay_slots_use_case.dart';
import '../../../domain/usecases/regenerate_group_relay_slots_use_case.dart';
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
  final RegenerateGroupRelaySlotsUseCase _regenerateRelaySlots;
  final RelaySlotTakeNotifier _takeNotifier;

  GroupRotationBoardBloc(
    @factoryParam String param1,
    this._getRelaySlots,
    this._takeRelaySlot,
    this._regenerateRelaySlots,
    this._takeNotifier,
  ) : groupId = param1,
      super(const GroupRotationBoardState()) {
    on<LoadRelaySlots>(_onLoad);
    on<LoadMoreRelaySlots>(_onLoadMore);
    on<TakeRelaySlotFromBoard>(_onTake);
    on<RegenerateBoard>(_onRegenerate);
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
          // Porsi sudah dipegang orang lain — pemegang barunya tak diketahui,
          // jadi state lokal pasti basi: papan dimuat ulang. Porsi ini juga
          // bukan lagi terbuka → kabarkan agar layar lain membuangnya.
          _takeNotifier.announceTaken(groupId: groupId, slotId: event.slotId);
          add(LoadRelaySlots(status: state.status, date: state.date));
          emit(state.copyWith(message: 'Giliran diambil. Sekarang milikmu.'));
        } else {
          emit(state.copyWith(error: failure.message, errorCode: failure.code));
        }
      },
      (taken) {
        // Sukses diambil pemanggil → papan diperbarui dari respons `take`
        // (§3.20.6) **tanpa memuat ulang daftar**. Kabarkan juga — lengkap
        // dengan porsinya — agar Detail bisa langsung menaruhnya di
        // "Giliranku" (bila gilirannya hari ini) tanpa `GET` ulang.
        _takeNotifier.announceTaken(
          groupId: groupId,
          slotId: event.slotId,
          slot: taken,
        );
        emit(
          state.copyWith(
            slots: _applyTakenLocally(state.slots, taken),
            message: 'Giliran diambil. Sekarang milikmu.',
          ),
        );
      },
    );
  }

  /// Papan dengan porsi [taken] hasil `take` (§3.20.6) diterapkan secara lokal.
  ///
  /// Masih cocok filter yang aktif → barisnya diganti versi terbaru (mis.
  /// `member` = pemanggil). Tidak lagi cocok (mis. filter `open` — porsi
  /// yang diambil bukan lagi terbuka) → dibuang dari daftar.
  List<KhatamRelaySlot> _applyTakenLocally(
    List<KhatamRelaySlot> slots,
    KhatamRelaySlot taken,
  ) {
    if (!_matchesFilter(taken)) {
      return slots.where((s) => s.id != taken.id).toList();
    }
    var changed = false;
    final next = <KhatamRelaySlot>[];
    for (final slot in slots) {
      if (slot.id == taken.id) {
        next.add(taken);
        changed = true;
      } else {
        next.add(slot);
      }
    }
    return changed ? next : slots;
  }

  /// Apakah [slot] masih cocok dengan filter papan yang aktif (§3.20.4).
  bool _matchesFilter(KhatamRelaySlot slot) {
    switch (state.status) {
      case 'open':
        return slot.isOpenForRelay;
      case 'all':
        return true;
      default:
        return slot.status.wireValue == state.status;
    }
  }

  /// Bangun ulang papan "besok ke depan" (§3.20.6b).
  ///
  /// Sukses → muat ulang papan dari halaman 1 (papan masa depan berubah).
  /// `409 RELAY_REGENERATE_BLOCKED` dipetakan ke pesan jumlah porsi penghalang.
  Future<void> _onRegenerate(
    RegenerateBoard event,
    Emitter<GroupRotationBoardState> emit,
  ) async {
    emit(state.copyWith(isRegenerating: true, clearError: true));
    final result = await _regenerateRelaySlots(groupId);
    await result.fold(
      (failure) async {
        if (_isRegenerateBlocked(failure)) {
          final count = _blockedSlotsCount(failure);
          emit(
            state.copyWith(
              isRegenerating: false,
              error: _regenerateBlockedMessage(count),
              errorCode: failure.code,
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            isRegenerating: false,
            error: failure.message,
            errorCode: failure.code,
          ),
        );
      },
      (_) async {
        emit(
          state.copyWith(
            isRegenerating: false,
            message: 'Papan giliran dibangun ulang untuk hari-hari berikutnya.',
            clearError: true,
          ),
        );
        // Muat ulang papan dari halaman 1 dengan filter yang sama.
        add(LoadRelaySlots(status: state.status, date: state.date));
      },
    );
  }

  bool _isRegenerateBlocked(Failure failure) =>
      failure is ServerFailure && failure.code == 'RELAY_REGENERATE_BLOCKED';

  /// Jumlah porsi penghalang dari `data.blockedSlots` error regenerate.
  int _blockedSlotsCount(Failure failure) {
    if (failure is! ServerFailure) return 0;
    final data = failure.data;
    if (data is! Map<String, dynamic>) return 0;
    final blocked = data['blockedSlots'];
    if (blocked is! List) return 0;
    return blocked.length;
  }

  String _regenerateBlockedMessage(int count) => count <= 0
      ? 'Papan tak bisa dibangun ulang: masih ada porsi yang sedang dibaca.'
      : 'Papan tak bisa dibangun ulang: $count porsi berikutnya sedang '
            'dibaca. Selesaikan dulu, lalu coba lagi.';

  void _onClearMessage(
    ClearBoardMessage event,
    Emitter<GroupRotationBoardState> emit,
  ) {
    if (state.message != null) {
      emit(state.copyWith(clearMessage: true));
    }
  }
}
