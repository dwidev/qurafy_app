import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/focus_lock_app.dart';
import '../../domain/usecases/get_focus_lock_config_use_case.dart';
import '../../domain/usecases/list_focus_lock_apps_use_case.dart';
import '../../domain/usecases/open_focus_lock_permission_settings_use_case.dart';
import '../../domain/usecases/request_focus_lock_auth_use_case.dart';
import '../../domain/usecases/save_focus_lock_apps_use_case.dart';
import 'focus_lock_app_picker_event.dart';
import 'focus_lock_app_picker_state.dart';

/// Layar pemilihan aplikasi Android.
///
/// iOS tidak memakai bloc ini: picker-nya milik sistem dan tidak pernah
/// menyerahkan daftar aplikasi ke Dart.
@injectable
class FocusLockAppPickerBloc
    extends Bloc<FocusLockAppPickerEvent, FocusLockAppPickerState> {
  final ListFocusLockAppsUseCase _listApps;
  final GetFocusLockConfigUseCase _getConfig;
  final SaveFocusLockAppsUseCase _save;
  final RequestFocusLockAuthUseCase _requestAuth;
  final OpenFocusLockPermissionSettingsUseCase _openSettings;

  FocusLockAppPickerBloc(
    this._listApps,
    this._getConfig,
    this._save,
    this._requestAuth,
    this._openSettings,
  ) : super(const FocusLockAppPickerInitial()) {
    on<FocusLockAppPickerLoadRequested>(_onLoadRequested);
    on<FocusLockAppPickerAuthRecheckRequested>(_onAuthRecheckRequested);
    on<FocusLockAppPickerQueryChanged>(_onQueryChanged);
    on<FocusLockAppPickerToggled>(_onToggled);
    on<FocusLockAppPickerSaveRequested>(_onSaveRequested);
    on<FocusLockAppPickerPermissionSettingsRequested>(
      _onPermissionSettingsRequested,
    );
  }

  Future<void> _onLoadRequested(
    FocusLockAppPickerLoadRequested event,
    Emitter<FocusLockAppPickerState> emit,
  ) async {
    emit(const FocusLockAppPickerLoading());

    final authStatus = (await _requestAuth(const NoParams()))
        .getOrElse((_) => FocusLockAuthStatus.notDetermined);
    final stored = (await _getConfig(const NoParams())).getOrElse((_) => null);

    final appsResult = await _listApps(const NoParams());
    await appsResult.fold(
      (failure) async {
        // Gagal baca daftar bukan masalah utama selama izin belum lengkap:
        // layar saat itu memang menampilkan langkah izin, dan daftarnya dibaca
        // ulang begitu izin menyala.
        if (authStatus != FocusLockAuthStatus.approved) {
          emit(FocusLockAppPickerReady(apps: const [], authStatus: authStatus));
          return;
        }

        emit(FocusLockAppPickerFailure(failure.message));
      },
      (apps) async {
        apps.sort(_byUserFacingOrder);
        emit(
          FocusLockAppPickerReady(
            apps: apps,
            selected: stored?.blockedPackages.toSet() ?? const {},
            authStatus: authStatus,
          ),
        );
      },
    );
  }

  Future<void> _onAuthRecheckRequested(
    FocusLockAppPickerAuthRecheckRequested event,
    Emitter<FocusLockAppPickerState> emit,
  ) async {
    final current = state;
    if (current is! FocusLockAppPickerReady) return;

    final result = await _requestAuth(const NoParams());
    final authStatus = result.getOrElse(
      (_) => FocusLockAuthStatus.notDetermined,
    );

    // Daftar kosong hanya mungkin karena pembacaan pertamanya gagal selagi izin
    // belum lengkap. Sekarang izinnya menyala, jadi daftarnya dibaca lagi —
    // kalau tidak, layar berhenti di daftar kosong tanpa cara memuatnya.
    if (authStatus == FocusLockAuthStatus.approved && current.apps.isEmpty) {
      await _onLoadRequested(const FocusLockAppPickerLoadRequested(), emit);
      return;
    }

    emit(current.copyWith(authStatus: authStatus));
  }

  void _onQueryChanged(
    FocusLockAppPickerQueryChanged event,
    Emitter<FocusLockAppPickerState> emit,
  ) {
    final current = state;
    if (current is! FocusLockAppPickerReady) return;

    emit(current.copyWith(query: event.query, clearSaveError: true));
  }

  void _onToggled(
    FocusLockAppPickerToggled event,
    Emitter<FocusLockAppPickerState> emit,
  ) {
    final current = state;
    if (current is! FocusLockAppPickerReady) return;

    final selected = Set<String>.of(current.selected);
    if (!selected.remove(event.packageName)) {
      selected.add(event.packageName);
    }

    emit(current.copyWith(selected: selected, clearSaveError: true));
  }

  Future<void> _onSaveRequested(
    FocusLockAppPickerSaveRequested event,
    Emitter<FocusLockAppPickerState> emit,
  ) async {
    final current = state;
    if (current is! FocusLockAppPickerReady || current.isSaving) return;

    // Sama seperti gerbang di layar, tapi ditegakkan di sini juga: native pasti
    // menolak pemasangan tanpa izin, dan penolakan itu datang sebagai kegagalan
    // simpan yang membingungkan — lebih baik dicegah sebelum dikirim.
    if (!current.isAuthorized) {
      emit(
        current.copyWith(
          saveError: 'Izin belum lengkap. Aktifkan dulu di Pengaturan Android.',
        ),
      );
      return;
    }

    if (current.selected.isEmpty) {
      emit(
        current.copyWith(
          saveError: 'Pilih minimal satu aplikasi untuk dikunci.',
        ),
      );
      return;
    }

    emit(current.copyWith(isSaving: true, clearSaveError: true));

    final result = await _save(
      SaveFocusLockAppsParams(current.selected.toList()),
    );
    result.fold(
      (failure) =>
          emit(current.copyWith(isSaving: false, saveError: failure.message)),
      (config) => emit(FocusLockAppPickerSaved(config)),
    );
  }

  /// Pintasan ke Pengaturan. Hasilnya sengaja tidak mengubah daftar: satu-
  /// satunya jalan untuk tahu izinnya sudah menyala adalah `AuthRecheckRequested`
  /// saat app kembali ke depan.
  Future<void> _onPermissionSettingsRequested(
    FocusLockAppPickerPermissionSettingsRequested event,
    Emitter<FocusLockAppPickerState> emit,
  ) async {
    final current = state;
    if (current is! FocusLockAppPickerReady) return;

    final result = await _openSettings(
      OpenFocusLockPermissionSettingsParams(event.settings),
    );
    result.fold(
      (failure) => emit(current.copyWith(saveError: failure.message)),
      (_) {},
    );
  }

  /// Aplikasi user dulu, aplikasi bawaan sistem di bawah, masing-masing urut
  /// nama. Daftar ini panjang, dan yang dicari user hampir selalu aplikasi yang
  /// dia pasang sendiri.
  static int _byUserFacingOrder(FocusLockApp a, FocusLockApp b) {
    if (a.isSystem != b.isSystem) return a.isSystem ? 1 : -1;
    return a.label.toLowerCase().compareTo(b.label.toLowerCase());
  }
}
