import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/usecases/set_group_consent_use_case.dart';

/// Event layar Privasi grup.
abstract class GroupPrivacyEvent extends Equatable {
  const GroupPrivacyEvent();

  @override
  List<Object?> get props => [];
}

/// Ubah visibilitas progres pemanggil ke anggota lain (§3.20.10).
///
/// [visibilityOn] `true` = progres **terlihat** (consent aktif), `false` =
/// disembunyikan. Nilai inilah yang dikirim `PUT`/`PATCH` consent.
class SetVisibility extends GroupPrivacyEvent {
  final bool visibilityOn;

  const SetVisibility(this.visibilityOn);

  @override
  List<Object?> get props => [visibilityOn];
}

/// Setel nilai sakelar awal **tanpa** menyentuh server.
///
/// Dipakai sekali saat layar dibuka: nilai visibilitas sudah diketahui pemanggil
/// (roster Detail) dan dioper lewat rute, jadi layar cukup menyemainya ke state
/// alih-alih memuat Detail (`GET /groups/{id}`).
class HydrateVisibility extends GroupPrivacyEvent {
  final bool visibilityOn;

  const HydrateVisibility(this.visibilityOn);

  @override
  List<Object?> get props => [visibilityOn];
}

/// Keadaan layar Privasi grup.
///
/// Sengaja **tidak** memuat Detail: satu-satunya nilai yang dibutuhkan layar ini
/// adalah sakelar visibilitas pemanggil, yang sudah diketahui pemanggil dan
/// dioper lewat rute — jadi tak ada `GET /groups/{id}` di sini.
class GroupPrivacyState extends Equatable {
  /// Nilai sakelar saat ini. `true` = progres terlihat (bawaan kontrak §3.20.0).
  final bool visibilityOn;

  /// Sedang menyimpan ke server (sakelar ditahan agar tak berkedip bolak-balik).
  final bool isSaving;

  final String? error;
  final String? errorCode;

  const GroupPrivacyState({
    this.visibilityOn = true,
    this.isSaving = false,
    this.error,
    this.errorCode,
  });

  GroupPrivacyState copyWith({
    bool? visibilityOn,
    bool? isSaving,
    String? error,
    String? errorCode,
    bool clearError = false,
  }) {
    return GroupPrivacyState(
      visibilityOn: visibilityOn ?? this.visibilityOn,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  @override
  List<Object?> get props => [visibilityOn, isSaving, error, errorCode];
}

/// BLoC Privasi grup — **tanpa pemuatan Detail**.
///
/// Layar ini hanya menyalakan/mematikan visibilitas progres pemanggil. Nilai
/// awalnya sudah diketahui pemanggil (roster Detail) dan dioper lewat rute, jadi
/// tak perlu `GET /groups/{id}` penuh. Mutasi memakai [SetGroupConsentUseCase]
/// yang sama dengan Detail, tetapi dijalankan di sini supaya layar mandiri.
///
/// Sakelar diperbarui optimistis lalu **dikembalikan** bila server menolak —
/// supaya UI terasa responsif tanpa berbohong saat gagal.
@injectable
class GroupPrivacyBloc extends Bloc<GroupPrivacyEvent, GroupPrivacyState> {
  final String groupId;
  final SetGroupConsentUseCase _setConsent;

  GroupPrivacyBloc(@factoryParam String param1, this._setConsent)
    : groupId = param1,
      super(const GroupPrivacyState()) {
    on<HydrateVisibility>(
      (event, emit) => emit(state.copyWith(visibilityOn: event.visibilityOn)),
    );
    on<SetVisibility>(_onSetVisibility);
  }

  Future<void> _onSetVisibility(
    SetVisibility event,
    Emitter<GroupPrivacyState> emit,
  ) async {
    if (event.visibilityOn == state.visibilityOn && !state.isSaving) return;
    final previous = state.visibilityOn;
    emit(
      state.copyWith(
        visibilityOn: event.visibilityOn,
        isSaving: true,
        clearError: true,
      ),
    );

    final result = await _setConsent(
      SetGroupConsentParams(
        groupId: groupId,
        visibilityOn: event.visibilityOn,
      ),
    );

    result.fold(
      // Gagal → kembalikan sakelar ke nilai semula + bawa pesan galat.
      (failure) => emit(
        state.copyWith(
          visibilityOn: previous,
          isSaving: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      // Sukses → pakai nilai yang dikonfirmasi server bila berbeda.
      (confirmed) => emit(
        state.copyWith(
          visibilityOn: confirmed,
          isSaving: false,
          clearError: true,
        ),
      ),
    );
  }
}
