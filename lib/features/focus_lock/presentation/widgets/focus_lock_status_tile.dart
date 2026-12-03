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
import 'focus_lock_failure_message.dart';

/// Kartu status Kunci Aplikasi.
///
/// Di iOS kartu ini menampilkan berapa aplikasi yang diblokir, **bukan
/// namanya**: app pihak ketiga hanya menerima token opaque dari Screen Time.
/// Di Android tidak ada yang bisa dihitung — semua aplikasi lain dikunci
/// sekaligus — dan satu-satunya yang bisa dilaporkan adalah izin overlay sudah
/// ada atau belum.
///
/// Android menampilkan satu baris tambahan untuk Jangan Ganggu, karena ia jalur
/// terpisah dengan izin sendiri: kuncinya bisa siap sementara notifikasi belum
/// ikut senyap, dan itu keadaan yang harus terlihat, bukan disimpulkan dari
/// baris kunci.
///
/// Widget ini tidak memanggil usecase langsung. Semua aksi lewat
/// `FocusLockBloc`, sesuai aturan layer di AGENTS.md.
class FocusLockStatusTile extends StatelessWidget {
  const FocusLockStatusTile({super.key});

  /// Dua baris di kartu ini sama-sama punya tombol izin, dan teksnya sama-sama
  /// "Izinkan". Key ini yang membedakan keduanya di test, bukan urutan widget.
  static const Key overlayActionKey = Key('focus_lock_overlay_action');
  static const Key dndActionKey = Key('focus_lock_dnd_action');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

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
        final actionLabel = _actionLabel(context, ready);
        final isActionEnabled = _isActionEnabled(ready);
        final isDndReady = ready?.isDndGranted ?? false;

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
              _statusRow(
                context,
                icon: isArmed ? LucideIcons.lock : LucideIcons.unlock,
                isActive: isArmed,
                title: l10n.focusAppLockTitle,
                subtitle: _subtitleFor(context, state, ready),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: QurafySpacing.space3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _outlinedAction(
                    context,
                    key: overlayActionKey,
                    label: actionLabel,
                    onPressed: (isBusy || !isActionEnabled)
                        ? null
                        : () => _onAction(context),
                  ),
                ),
              ],
              // Baris Jangan Ganggu hanya ada di Android. iOS tidak punya
              // padanannya di fitur ini, dan baris yang selalu berbunyi "tidak
              // tersedia" hanya menambah kebisingan.
              if (_isAndroid) ...[
                const SizedBox(height: QurafySpacing.space3),
                Container(height: 1.0, color: colors.edgeSoft),
                const SizedBox(height: QurafySpacing.space3),
                _statusRow(
                  context,
                  icon: isDndReady ? LucideIcons.bellOff : LucideIcons.bell,
                  isActive: isDndReady,
                  title: l10n.focusDndTitle,
                  subtitle: _dndSubtitle(context, ready),
                ),
                if (!isDndReady) ...[
                  const SizedBox(height: QurafySpacing.space3),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _outlinedAction(
                      context,
                      key: dndActionKey,
                      label: l10n.focusAllow,
                      onPressed: isBusy ? null : () => _onDndAction(context),
                    ),
                  ),
                ],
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
  String? _actionLabel(BuildContext context, FocusLockReady? ready) {
    if (ready == null) return null;
    final l10n = context.l10n;

    if (_isAndroid) {
      return ready.authStatus == FocusLockAuthStatus.approved
          ? l10n.focusAllowed
          : l10n.focusAllow;
    }

    return ready.isSelectionValid
        ? l10n.focusSelectApps
        : l10n.focusReselectApps;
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

  void _onDndAction(BuildContext context) {
    context.read<FocusLockBloc>().add(
      const FocusLockPermissionSettingsRequested(
        FocusLockPermissionSettings.dnd,
      ),
    );
  }

  /// Kalimat baris Jangan Ganggu. Keadaan "sedang diperiksa" dibedakan dari
  /// "izinnya belum ada": keduanya menghasilkan kalimat izin yang sama kalau
  /// tidak dipisah, dan user yang baru membuka kartu ini akan mengira izinnya
  /// hilang.
  String _dndSubtitle(BuildContext context, FocusLockReady? ready) {
    final l10n = context.l10n;
    if (ready == null) return l10n.focusCheckingDnd;
    if (!ready.isDndGranted) return l10n.focusDndPermissionRequired;
    if (!ready.isDndActive) return l10n.focusDndReady;
    return l10n.focusDndActive;
  }

  /// Ikon, judul, dan kalimat status — bentuk yang sama untuk baris kunci dan
  /// baris Jangan Ganggu, supaya dua baris di kartu yang sama tidak berbeda
  /// bahasa visualnya.
  Widget _statusRow(
    BuildContext context, {
    required IconData icon,
    required bool isActive,
    required String title,
    required String subtitle,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Icon(icon, color: isActive ? colors.accent : colors.muted, size: 20),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: typography.body.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 14.0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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
    );
  }

  Widget _outlinedAction(
    BuildContext context, {
    required Key key,
    required String label,
    required VoidCallback? onPressed,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return TextButton(
      key: key,
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: colors.ink,
        disabledForegroundColor: colors.accent,
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space3,
          vertical: QurafySpacing.space2,
        ),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.edge, width: 1.0),
          borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
        ),
      ),
      child: Text(
        label,
        style: typography.caption.copyWith(
          color: colors.ink,
          fontSize: 12.0,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Pesan status. Nada netral untuk semua kegagalan: aturan desain melarang
  /// merah di luar aksi utama, dan izin yang ditolak bukan kesalahan user.
  String _subtitleFor(
    BuildContext context,
    FocusLockState state,
    FocusLockReady? ready,
  ) {
    final l10n = context.l10n;
    if (state is FocusLockFailure) {
      return focusLockFailureMessage(context, state);
    }
    if (ready == null) return l10n.focusCheckingLock;

    switch (ready.authStatus) {
      case FocusLockAuthStatus.unsupported:
        return _isAndroid
            ? l10n.focusAndroidVersionRequired
            : l10n.focusIosVersionRequired;
      case FocusLockAuthStatus.denied:
        return _isAndroid
            ? l10n.focusAndroidPermissionDenied
            : l10n.focusIosPermissionDenied;
      case FocusLockAuthStatus.notDetermined:
        if (_isAndroid) return l10n.focusOverlayPermissionRequired;
    }

    if (_isAndroid) {
      return ready.isShieldActive
          ? l10n.focusAndroidShieldActive
          : l10n.focusAndroidShieldReady;
    }

    if (!ready.isSelectionValid) return l10n.focusIosSelectionInvalid;
    if (!ready.hasSelection) return l10n.focusIosNoAppsSelected;

    return ready.isShieldActive
        ? l10n.focusIosAppsLocked(ready.blockedCount)
        : l10n.focusIosAppsReady(ready.blockedCount);
  }
}
