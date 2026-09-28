import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../bloc/focus_lock_bloc.dart';
import '../bloc/focus_lock_event.dart';
import '../bloc/focus_lock_state.dart';

/// Kartu status Kunci Aplikasi.
///
/// Di iOS kartu ini menampilkan berapa aplikasi yang diblokir, **bukan
/// namanya**: app pihak ketiga hanya menerima token opaque dari Screen Time.
/// Di Android tidak ada yang bisa dihitung — semua aplikasi lain dikunci
/// sekaligus — dan satu-satunya yang bisa dilaporkan adalah izin overlay sudah
/// ada atau belum.
///
/// Widget ini tidak memanggil usecase langsung. Semua aksi lewat
/// `FocusLockBloc`, sesuai aturan layer di AGENTS.md.
class FocusLockStatusTile extends StatelessWidget {
  const FocusLockStatusTile({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocBuilder<FocusLockBloc, FocusLockState>(
      builder: (context, state) {
        final ready = state is FocusLockReady ? state : null;
        final isBusy = state is FocusLockLoading;
        final isArmed =
            ready != null &&
            focusLockIsArmed(
              isAndroid: _isAndroid,
              authStatus: ready.authStatus,
              hasSelection: ready.hasSelection,
            );
        final actionLabel = _actionLabel(ready);
        final isActionEnabled = _isActionEnabled(ready);

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: QurafySpacing.space3,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: colors.edgeSoft, width: 1.0),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isArmed ? LucideIcons.lock : LucideIcons.unlock,
                    color: isArmed ? colors.accent : colors.muted,
                    size: 20,
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kunci Aplikasi',
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 14.0,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _subtitleFor(state, ready),
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.0,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: QurafySpacing.space3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: (isBusy || !isActionEnabled)
                        ? null
                        : () => _onAction(context),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.ink,
                      disabledForegroundColor: colors.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space3,
                        vertical: QurafySpacing.space2,
                      ),
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: colors.edge, width: 1.0),
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusMd,
                        ),
                      ),
                    ),
                    child: Text(
                      actionLabel,
                      style: typography.caption.copyWith(
                        color: colors.ink,
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Label tombol. Sesudah izin diberikan di Android, tombolnya berubah jadi
  /// penanda "Diizinkan" yang mati — bukan hilang. Tombol yang hilang membuat
  /// user yang baru kembali dari Pengaturan tidak melihat bukti apa pun bahwa
  /// izinnya sudah terbaca.
  String? _actionLabel(FocusLockReady? ready) {
    if (ready == null) return null;

    if (_isAndroid) {
      return ready.authStatus == FocusLockAuthStatus.approved
          ? 'Diizinkan'
          : 'Izinkan';
    }

    return ready.isSelectionValid ? 'Pilih Aplikasi' : 'Pilih Ulang';
  }

  bool _isActionEnabled(FocusLockReady? ready) {
    if (ready == null) return false;
    if (!_isAndroid) return true;

    return ready.authStatus != FocusLockAuthStatus.approved;
  }

  void _onAction(BuildContext context) {
    final bloc = context.read<FocusLockBloc>();

    if (_isAndroid) {
      bloc.add(
        const FocusLockPermissionSettingsRequested(
          FocusLockPermissionSettings.overlay,
        ),
      );
      return;
    }

    bloc.add(const FocusLockAppsPickRequested());
  }

  /// Pesan status. Nada netral untuk semua kegagalan: aturan desain melarang
  /// merah di luar aksi utama, dan izin yang ditolak bukan kesalahan user.
  String _subtitleFor(FocusLockState state, FocusLockReady? ready) {
    if (state is FocusLockFailure) return state.message;
    if (ready == null) return 'Memeriksa status kunci aplikasi...';

    // Kalimat izin dan kalimat status sama di semua layar: diambil dari helper
    // bersama supaya tidak ada salinan khusus platform yang tertinggal di sini.
    final permissionCopy = focusLockPermissionCopy(
      ready.authStatus,
      isAndroid: _isAndroid,
    );
    if (permissionCopy != null) return permissionCopy;

    return focusLockReadyCopy(
      isAndroid: _isAndroid,
      isShieldActive: ready.isShieldActive,
      isSelectionValid: ready.isSelectionValid,
      hasSelection: ready.hasSelection,
      blockedCount: ready.blockedCount,
    );
  }
}
