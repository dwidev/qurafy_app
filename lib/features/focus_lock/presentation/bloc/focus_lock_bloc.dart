import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/focus_lock_config.dart';
import '../../domain/usecases/apply_focus_lock_use_case.dart';
import '../../domain/usecases/get_focus_lock_config_use_case.dart';
import '../../domain/usecases/get_focus_lock_status_use_case.dart';
import '../../domain/usecases/open_focus_lock_permission_settings_use_case.dart';
import '../../domain/usecases/pick_focus_lock_apps_use_case.dart';
import '../../domain/usecases/reconcile_focus_lock_use_case.dart';
import '../../domain/usecases/release_focus_lock_use_case.dart';
import 'focus_lock_event.dart';
import 'focus_lock_state.dart';

/// Satu-satunya pintu UI ke fitur fokus kunci.
///
/// Semua keputusan bisnis ada di usecase; bloc hanya memindahkan hasilnya ke
/// state dan menerjemahkan kegagalan jadi pesan.
@injectable
class FocusLockBloc extends Bloc<FocusLockEvent, FocusLockState> {
  final GetFocusLockConfigUseCase _getConfig;
  final GetFocusLockStatusUseCase _getStatus;
  final PickFocusLockAppsUseCase _pickApps;
  final ApplyFocusLockUseCase _apply;
  final ReleaseFocusLockUseCase _release;
  final ReconcileFocusLockUseCase _reconcile;
  final OpenFocusLockPermissionSettingsUseCase _openSettings;

  FocusLockBloc(
    this._getConfig,
    this._getStatus,
    this._pickApps,
    this._apply,
    this._release,
    this._reconcile,
    this._openSettings,
  ) : super(const FocusLockInitial()) {
    on<FocusLockLoadRequested>(_onLoadRequested);
    on<FocusLockAppsPickRequested>(_onAppsPickRequested);
    on<FocusLockApplyRequested>(_onApplyRequested);
    on<FocusLockReleaseRequested>(_onReleaseRequested);
    on<FocusLockReconcileRequested>(_onReconcileRequested);
    on<FocusLockPermissionSettingsRequested>(_onPermissionSettingsRequested);
  }

  /// Membaca config tersimpan **dan** status langsung dari platform.
  ///
  /// Statusnya harus datang dari platform, bukan dari config: izin Android
  /// hanya bisa diubah user di Pengaturan sistem, jadi config akan terus
  /// berbohong sesudah user menyalakan izin overlay di sana.
  Future<void> _onLoadRequested(
    FocusLockLoadRequested event,
    Emitter<FocusLockState> emit,
  ) async {
    emit(const FocusLockLoading());

    final result = await _getConfig(const NoParams());
    final status = await _readStatusQuietly();
    if (status == null) {
      result.fold(
        (failure) => emit(FocusLockFailure(failure.message)),
        (config) => emit(
          FocusLockReady(
            config: config,
            authStatus: config?.authStatus ?? FocusLockAuthStatus.notDetermined,
          ),
        ),
      );
      return;
    }

    result.fold(
      (failure) => emit(FocusLockFailure(failure.message)),
      (config) => emit(
        FocusLockReady(
          config: config,
          authStatus: status.authStatus,
          isShieldActive: status.isShieldActive,
          isSelectionValid: status.isSelectionValid,
        ),
      ),
    );
  }

  /// Pemilihan aplikasi milik sistem (iOS). Hasil `null` berarti user menutup
  /// picker tanpa memilih, dan di situ pilihan lama yang dipakai — bukan
  /// dianggap pilihan kosong.
  Future<void> _onAppsPickRequested(
    FocusLockAppsPickRequested event,
    Emitter<FocusLockState> emit,
  ) async {
    emit(const FocusLockLoading());

    final result = await _pickApps(const NoParams());
    await result.fold(
      (failure) async => emit(FocusLockFailure(failure.message)),
      (config) async {
        final current = config ?? await _loadConfigQuietly();
        emit(
          FocusLockReady(
            config: current,
            authStatus:
                current?.authStatus ?? FocusLockAuthStatus.notDetermined,
          ),
        );
      },
    );
  }

  Future<void> _onApplyRequested(
    FocusLockApplyRequested event,
    Emitter<FocusLockState> emit,
  ) async {
    emit(const FocusLockLoading());

    final result = await _apply(const NoParams());
    await result.fold(
      (failure) async => emit(FocusLockFailure(failure.message)),
      (applied) async {
        final config = await _loadConfigQuietly();
        emit(
          FocusLockReady(
            config: config,
            authStatus: config?.authStatus ?? FocusLockAuthStatus.notDetermined,
            isShieldActive: applied,
          ),
        );
      },
    );
  }

  Future<void> _onReleaseRequested(
    FocusLockReleaseRequested event,
    Emitter<FocusLockState> emit,
  ) async {
    emit(const FocusLockLoading());

    final result = await _release(const NoParams());
    await result.fold(
      (failure) async => emit(FocusLockFailure(failure.message)),
      (_) async {
        final config = await _loadConfigQuietly();
        emit(
          FocusLockReady(
            config: config,
            authStatus: config?.authStatus ?? FocusLockAuthStatus.notDetermined,
          ),
        );
      },
    );
  }

  Future<void> _onReconcileRequested(
    FocusLockReconcileRequested event,
    Emitter<FocusLockState> emit,
  ) async {
    emit(const FocusLockLoading());

    final result = await _reconcile(
      ReconcileFocusLockParams(hasActiveSession: event.hasActiveSession),
    );

    await result.fold(
      (failure) async => emit(FocusLockFailure(failure.message)),
      (action) async {
        final config = await _loadConfigQuietly();
        emit(
          FocusLockReady(
            config: config,
            authStatus: config?.authStatus ?? FocusLockAuthStatus.notDetermined,
            // `none` hanya berarti shield aktif kalau memang ada sesi yang
            // menahannya.
            isShieldActive:
                action != FocusLockReconcileAction.released &&
                action != FocusLockReconcileAction.unsupported &&
                event.hasActiveSession,
            isSelectionValid:
                action != FocusLockReconcileAction.selectionInvalid,
          ),
        );
      },
    );
  }

  /// Pintasan ke Pengaturan Android. Tidak ada state baru saat berhasil: yang
  /// berubah cuma izin di sistem, dan statusnya dibaca ulang lewat
  /// `FocusLockLoadRequested` begitu user kembali ke app.
  Future<void> _onPermissionSettingsRequested(
    FocusLockPermissionSettingsRequested event,
    Emitter<FocusLockState> emit,
  ) async {
    final result = await _openSettings(
      OpenFocusLockPermissionSettingsParams(event.settings),
    );

    result.fold((failure) => emit(FocusLockFailure(failure.message)), (_) {});
  }

  /// Pembacaan pendukung setelah aksi utama. Kegagalannya tidak boleh menimpa
  /// hasil aksi utama yang sudah berhasil.
  Future<FocusLockConfig?> _loadConfigQuietly() async {
    final result = await _getConfig(const NoParams());
    return result.getOrElse((_) => null);
  }

  /// Pembacaan status platform yang boleh gagal tanpa menjatuhkan layar.
  ///
  /// Kegagalannya sengaja disenyapkan: kartu status tetap bisa menampilkan
  /// config tersimpan walau platformnya belum bisa ditanya, dan sesi baca tidak
  /// boleh batal hanya karena pembacaan pendukung ini.
  Future<FocusLockStatus?> _readStatusQuietly() async {
    try {
      final result = await _getStatus(const NoParams());
      return result.toNullable();
    } catch (_) {
      return null;
    }
  }
}
