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

/// Kartu status fokus kunci: berapa aplikasi yang diblokir dan tombol untuk
/// memilihnya.
///
/// Jumlah aplikasi ditampilkan, **bukan namanya**. iOS hanya memberi token
/// opaque kepada app pihak ketiga, jadi nama aplikasi memang tidak tersedia.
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
                    ready?.hasSelection == true
                        ? LucideIcons.lock
                        : LucideIcons.unlock,
                    color: ready?.hasSelection == true
                        ? colors.accent
                        : colors.muted,
                    size: 20,
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kunci Aplikasi Lain',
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
              const SizedBox(height: QurafySpacing.space3),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: isBusy
                      ? null
                      : () => context.read<FocusLockBloc>().add(
                          const FocusLockAppsPickRequested(),
                        ),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.ink,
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
                    ready?.isSelectionValid == false
                        ? 'Pilih Ulang'
                        : 'Pilih Aplikasi',
                    style: typography.caption.copyWith(
                      color: colors.ink,
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Platform dipakai untuk memilih salinan status izin: Android meminta akses
  /// pakai dan overlay, iOS meminta Screen Time.
  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Pesan status. Nada netral untuk semua kegagalan: aturan desain melarang
  /// merah di luar aksi utama, dan izin yang ditolak bukan kesalahan user.
  String _subtitleFor(FocusLockState state, FocusLockReady? ready) {
    if (state is FocusLockFailure) return state.message;
    if (ready == null) return 'Memeriksa status kunci aplikasi...';

    // Kalimat izin sama di semua layar: diambil dari helper bersama supaya
    // tidak ada salinan khusus iOS yang tertinggal di sini.
    final permissionCopy = focusLockPermissionCopy(
      ready.authStatus,
      isAndroid: _isAndroid,
    );
    if (permissionCopy != null) return permissionCopy;

    if (!ready.isSelectionValid) {
      return 'Pilihan aplikasi sebelumnya tidak lagi valid. Pilih ulang, ya.';
    }

    if (!ready.hasSelection) {
      return 'Belum ada aplikasi yang dipilih.';
    }

    if (ready.isShieldActive) {
      return '${ready.blockedCount} aplikasi terkunci selama sesi baca.';
    }

    return '${ready.blockedCount} aplikasi siap dikunci saat sesi baca dimulai.';
  }
}
