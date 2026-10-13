import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/khatam_group.dart';
import '../../../domain/repositories/khatam_group_repository.dart';
import '../../../domain/usecases/update_group_use_case.dart';

/// Event layar Kelola grup (pengaturan grup).
abstract class GroupSettingsEvent extends Equatable {
  const GroupSettingsEvent();

  @override
  List<Object?> get props => [];
}

/// Simpan nama grup baru (host).
class SaveGroupName extends GroupSettingsEvent {
  final String name;

  const SaveGroupName(this.name);

  @override
  List<Object?> get props => [name];
}

/// Ubah tanggal target grup (host). [targetDate] format wire `YYYY-MM-DD`.
class SaveTargetDate extends GroupSettingsEvent {
  final String targetDate;

  const SaveTargetDate(this.targetDate);

  @override
  List<Object?> get props => [targetDate];
}

/// Keadaan layar Kelola grup.
///
/// Sengaja **tidak** memuat Detail: hanya hasil mutasi terakhir (grup yang
/// diperbarui server) + status simpan. Nilai awal nama & tanggal target dipegang
/// layar, dioper lewat rute — jadi tak ada `GET /groups/{id}` di sini.
class GroupSettingsState extends Equatable {
  final bool isSaving;

  /// Grup hasil `PATCH` terakhir (`null` selama belum ada simpanan sukses).
  /// Membawa nama & tanggal target terbaru untuk diselaraskan layar.
  final KhatamGroup? updatedGroup;

  final String? error;
  final String? errorCode;

  const GroupSettingsState({
    this.isSaving = false,
    this.updatedGroup,
    this.error,
    this.errorCode,
  });

  GroupSettingsState copyWith({
    bool? isSaving,
    KhatamGroup? updatedGroup,
    String? error,
    String? errorCode,
    bool clearError = false,
  }) {
    return GroupSettingsState(
      isSaving: isSaving ?? this.isSaving,
      updatedGroup: updatedGroup ?? this.updatedGroup,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  @override
  List<Object?> get props => [isSaving, updatedGroup, error, errorCode];
}

/// BLoC Kelola grup (host) — **tanpa pemuatan Detail**.
///
/// Layar ini hanya menyunting nama & tanggal target. Keduanya sudah diketahui
/// pemanggil (Detail/ruang tunggu) dan dioper lewat rute, jadi tak perlu
/// `GET /groups/{id}` penuh. Mutasi memakai [UpdateGroupUseCase] yang sama
/// dengan Detail, tetapi dijalankan di sini supaya layar ini mandiri dan
/// hasilnya langsung tercermin tanpa memuat ulang Detail.
@injectable
class GroupSettingsBloc extends Bloc<GroupSettingsEvent, GroupSettingsState> {
  final String groupId;
  final UpdateGroupUseCase _updateGroup;

  GroupSettingsBloc(@factoryParam String param1, this._updateGroup)
    : groupId = param1,
      super(const GroupSettingsState()) {
    on<SaveGroupName>(_onSaveName);
    on<SaveTargetDate>(_onSaveTargetDate);
  }

  Future<void> _onSaveName(
    SaveGroupName event,
    Emitter<GroupSettingsState> emit,
  ) async {
    final name = event.name.trim();
    if (name.isEmpty) return;
    await _update(emit, UpdateGroupParams(groupId: groupId, name: name));
  }

  Future<void> _onSaveTargetDate(
    SaveTargetDate event,
    Emitter<GroupSettingsState> emit,
  ) async {
    await _update(
      emit,
      UpdateGroupParams(groupId: groupId, targetDate: event.targetDate),
    );
  }

  Future<void> _update(
    Emitter<GroupSettingsState> emit,
    UpdateGroupParams params,
  ) async {
    // Selain nama/tanggal kosong, tak ada yang perlu dikirim. Use case menolak
    // nama kosong lebih awal (§ GROUP_NAME_REQUIRED).
    emit(state.copyWith(isSaving: true, clearError: true));
    final result = await _updateGroup(params);
    result.fold(
      (failure) => emit(
        state.copyWith(
          isSaving: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (group) => emit(
        state.copyWith(isSaving: false, updatedGroup: group, clearError: true),
      ),
    );
  }
}
