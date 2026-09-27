import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/focus_lock_config.dart';
import '../../domain/usecases/apply_focus_lock_use_case.dart';
import '../../domain/usecases/get_focus_lock_config_use_case.dart';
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
  final PickFocusLockAppsUseCase _pickApps;
  final ApplyFocusLockUseCase _apply;
  final ReleaseFocusLockUseCase _release;
  final ReconcileFocusLockUseCase _reconcile;

  FocusLockBloc(
    this._getConfig,
    this._pickApps,
    this._apply,
    this._release,
    this._reconcile,
  ) : super(const FocusLockInitial()) {
    on<FocusLockLoadRequested>(_onLoadRequested);
    on<FocusLockAppsPickRequested>(_onAppsPickRequested);
    on<FocusLockApplyRequested>(_onApplyRequested);
    on<FocusLockReleaseRequested>(_onReleaseRequested);
    on<FocusLockReconcileRequested>(_onReconcileRequested);
  }

  Future<void> _onLoadRequested(
    FocusLockLoadRequested event,
    Emitter<FocusLockState> emit,
  ) async {
    emit(const FocusLockLoading());

    final result = await _getConfig(const NoParams());
    result.fold(
      (failure) => emit(FocusLockFailure(failure.message)),
      (config) => emit(
        FocusLockReady(
          config: config,
          authStatus: config?.authStatus ?? FocusLockAuthStatus.notDetermined,
        ),
      ),
    );
  }

  Future<void> _onAppsPickRequested(
    FocusLockAppsPickRequested event,
    Emitter<FocusLockState> emit,
  ) async {
    emit(const FocusLockLoading());

    final result = await _pickApps(const NoParams());
    await result.fold(
      (failure) async => emit(FocusLockFailure(failure.message)),
      (picked) async {
        // User membatalkan picker: pakai kembali pilihan yang lama.
        final config = picked ?? await _loadConfigQuietly();
        emit(
          FocusLockReady(
            config: config,
            authStatus: config?.authStatus ?? FocusLockAuthStatus.notDetermined,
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

  /// Pembacaan pendukung setelah aksi utama. Kegagalannya tidak boleh menimpa
  /// hasil aksi utama yang sudah berhasil.
  Future<FocusLockConfig?> _loadConfigQuietly() async {
    final result = await _getConfig(const NoParams());
    return result.getOrElse((_) => null);
  }
}
