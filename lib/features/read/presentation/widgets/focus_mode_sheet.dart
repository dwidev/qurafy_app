import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_flags.dart';
import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_event.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_state.dart';

class FocusModeSheet extends StatefulWidget {
  final int? dayNumber;
  final String? targetTitle;
  final String? estimatedReading;
  final bool isResume;
  final void Function(bool isPhysical, bool isFocusMode) onStart;

  const FocusModeSheet({
    super.key,
    this.dayNumber,
    this.targetTitle,
    this.estimatedReading,
    this.isResume = false,
    required this.onStart,
  });

  @override
  State<FocusModeSheet> createState() => _FocusModeSheetState();
}

class _FocusModeSheetState extends State<FocusModeSheet> {
  bool _isPhysical = false;
  bool _isFocusMode = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Android memilih aplikasi di layar Qurafy sendiri, jadi baris ini yang
    // membuka layarnya. Sesudah layar itu ditutup, config dibaca ulang supaya
    // jumlah aplikasi terkunci ikut terbarui.
    return BlocListener<FocusLockBloc, FocusLockState>(
      listenWhen: (_, current) => current is FocusLockPickerRequested,
      listener: (context, state) => _openAppPicker(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space2,
          QurafySpacing.space4,
          QurafySpacing.space6,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.isResume ? 'Lanjutkan Membaca' : 'Mulai Membaca',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 20.0,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(LucideIcons.x, color: colors.ink, size: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space4),

            // Target Card Info
            Container(
              padding: const EdgeInsets.all(QurafySpacing.space4),
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.accentSoft,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'HARI KE-${widget.dayNumber ?? 1}',
                                style: typography.caption.copyWith(
                                  color: colors.accent,
                                  fontSize: 9.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.isResume
                                  ? 'LANJUTKAN TARGET'
                                  : 'TARGET HARI INI',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 10.0,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.targetTitle ?? 'Al-Baqarah 1 → 10',
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 16.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Icon(LucideIcons.clock, color: colors.muted, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        widget.estimatedReading != null
                            ? '~${widget.estimatedReading}'
                            : '~10 mnt',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),

            // UX: Media Selection Title
            Text(
              'METODE MEMBACA',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                fontSize: 10.0,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),

            // Media Selection Buttons Side-by-Side
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _isPhysical = false;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: !_isPhysical
                            ? colors.accentSoft
                            : colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: !_isPhysical ? colors.accent : colors.edge,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.smartphone,
                            color: !_isPhysical ? colors.accent : colors.muted,
                            size: 20,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Baca di App',
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                              fontSize: 13.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _isPhysical = true;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: _isPhysical ? colors.accentSoft : colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _isPhysical ? colors.accent : colors.edge,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.bookOpen,
                            color: _isPhysical ? colors.accent : colors.muted,
                            size: 20,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Al-Quran Fisik',
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                              fontSize: 13.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Blok Focus Mode hanya dirender saat fitur kunci aplikasi menyala.
            //
            // Di sheet ini Focus Mode selalu berarti satu paket: batasi distraksi
            // sambil mengunci aplikasi lain. Selama `focusLockEnabled` masih false
            // janji itu tidak bisa ditepati, jadi switchnya tidak ditampilkan sama
            // sekali dan sesi berjalan sebagai sesi biasa (`_effectiveFocusMode`).
            if (FeatureFlags.focusLockEnabled) ...[
              const SizedBox(height: QurafySpacing.space4),

              // Focus Mode + kunci aplikasi dalam satu kartu.
              //
              // Dua baris ini saling bergantung: mengunci aplikasi lain hanya masuk
              // akal kalau Focus Mode menyala. Menaruhnya di container terpisah
              // membuat keduanya terbaca seperti dua opsi lepas.
              Container(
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
                          _isFocusMode ? LucideIcons.lock : LucideIcons.unlock,
                          color: _isFocusMode ? colors.accent : colors.muted,
                          size: 20,
                        ),
                        const SizedBox(width: QurafySpacing.space3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Focus Mode',
                                style: typography.body.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.ink,
                                  fontSize: 14.0,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Batasi distraksi & kunci aplikasi lain.',
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 11.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: _isFocusMode,
                          activeThumbColor: colors.accent,
                          activeTrackColor: colors.accentSoft,
                          onChanged: (val) {
                            setState(() {
                              _isFocusMode = val;
                            });
                          },
                        ),
                      ],
                    ),

                    // Baris kunci aplikasi hanya berguna kalau shield memang bisa
                    // dipasang dan Focus Mode menyala. Kartu ini sendiri hanya
                    // dirender saat fitur menyala, jadi cukup cek saklar fokus.
                    if (_isFocusMode) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: QurafySpacing.space3,
                        ),
                        child: Divider(
                          height: 1.0,
                          thickness: 1.0,
                          color: colors.edgeSoft,
                        ),
                      ),
                      _buildFocusLockRow(),
                    ],
                  ],
                ),
              ),

              // Dynamic warning message if Focus Mode is toggled ON
              AnimatedSize(
                duration: const Duration(milliseconds: 150),
                child: Container(
                  height: _isFocusMode ? null : 0,
                  padding: _isFocusMode
                      ? const EdgeInsets.only(
                          top: QurafySpacing.space3,
                          left: QurafySpacing.space1,
                          right: QurafySpacing.space1,
                        )
                      : EdgeInsets.zero,
                  child: _isFocusMode
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              LucideIcons.alertCircle,
                              color: colors.muted,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _focusModeWarning,
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 11.0,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],

            const SizedBox(height: QurafySpacing.space6),

            // Primary Confirm Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  widget.onStart(_isPhysical, _effectiveFocusMode);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.ink,
                  foregroundColor: colors.paper,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  widget.isResume ? 'Lanjutkan Membaca' : 'Mulai Membaca',
                  style: typography.body.copyWith(
                    color: colors.paper,
                    fontWeight: FontWeight.bold,
                    fontSize: 15.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Membuka layar pemilihan aplikasi Android, lalu menyegarkan jumlah aplikasi
  /// terkunci. Bloc dipegang sebelum `await` supaya tidak perlu menyentuh
  /// `context` lagi sesudah layar ditutup.
  Future<void> _openAppPicker(BuildContext context) async {
    final bloc = context.read<FocusLockBloc>();
    await context.push(AppRouter.focusLockAppPickerPath);

    bloc.add(const FocusLockLoadRequested());
  }

  /// Platform dipakai untuk memilih salinan status izin: Android meminta akses
  /// pakai dan overlay, iOS meminta Screen Time.
  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Peringatan di bawah saklar fokus. Kartu ini hanya dirender saat fitur
  /// kunci aplikasi menyala, jadi teksnya selalu menjanjikan penguncian.
  String get _focusModeWarning => _isPhysical
      ? 'Aplikasi lain di perangkat akan terkunci sampai target membaca selesai. Keluar lebih awal tetap bisa lewat dialog konfirmasi.'
      : 'Aplikasi lain di perangkat akan terkunci selama sesi baca ini berlangsung.';

  /// Nilai Focus Mode yang benar-benar dikirim ke sesi.
  ///
  /// Saat saklar rilis mati, blok Focus Mode tidak dirender sama sekali, jadi
  /// tidak boleh ada sesi fokus tersembunyi yang tidak bisa dimatikan user.
  bool get _effectiveFocusMode => FeatureFlags.focusLockEnabled && _isFocusMode;

  /// Baris kedua di dalam kartu Focus Mode: pintasan ke pemilihan aplikasi.
  ///
  /// Bentuknya sengaja dibuat sebangun dengan baris Focus Mode di atasnya:
  /// ikon, judul, status, lalu satu kontrol di ujung kanan. Tombolnya ghost
  /// tanpa border — aksi sekunder tidak perlu bingkai sendiri, dan barisnya
  /// jadi tidak terbaca sebagai dua pola berbeda dalam satu kartu.
  ///
  /// Salinan lokal dari tile status di fitur `focus_lock`. AGENTS.md §2.3
  /// melarang impor widget lintas fitur, jadi tampilannya dibangun ulang di
  /// sini dengan token yang sama.
  Widget _buildFocusLockRow() {
    final colors = context.colors;
    final typography = context.typography;

    return BlocBuilder<FocusLockBloc, FocusLockState>(
      builder: (context, state) {
        final ready = state is FocusLockReady ? state : null;
        final hasSelection = ready?.hasSelection ?? false;
        final isLoading = state is FocusLockLoading;

        return Row(
          children: [
            Icon(
              hasSelection ? LucideIcons.lock : LucideIcons.unlock,
              color: hasSelection ? colors.accent : colors.muted,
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
                    _focusLockSubtitle(state, ready),
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.0,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            TextButton(
              onPressed: isLoading
                  ? null
                  : () => context.read<FocusLockBloc>().add(
                      const FocusLockAppsPickRequested(),
                    ),
              style: TextButton.styleFrom(
                foregroundColor: colors.ink,
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space2,
                  vertical: QurafySpacing.space2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                ),
              ),
              child: Text(
                hasSelection ? 'Atur' : 'Pilih',
                style: typography.caption.copyWith(
                  color: isLoading ? colors.faint : colors.ink,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Status satu baris di bawah judul. Sengaja pendek: baris ini berbagi ruang
  /// dengan tombol aksi di ujung kanan, jadi kalimat panjang langsung membuat
  /// kartu terlihat penuh.
  String _focusLockSubtitle(FocusLockState state, FocusLockReady? ready) {
    if (state is FocusLockFailure) return state.message;
    if (ready == null) return 'Memeriksa status kunci...';

    // Syarat izin Android (akses pakai + overlay) tidak sama dengan iOS
    // (Screen Time), jadi kalimatnya diambil dari helper bersama. Helper
    // mengembalikan null saat izin sudah lengkap atau saat platformnya
    // meminta izin sendiri, dan sisanya jatuh ke status pemilihan di bawah.
    final permissionCopy = focusLockPermissionCopy(
      ready.authStatus,
      isAndroid: _isAndroid,
    );
    if (permissionCopy != null) return permissionCopy;

    if (!ready.isSelectionValid) return 'Pilihan sebelumnya tidak valid lagi.';
    if (!ready.hasSelection) return 'Belum ada aplikasi dipilih.';
    if (ready.isShieldActive) return '${ready.blockedCount} aplikasi terkunci.';
    return '${ready.blockedCount} aplikasi siap dikunci.';
  }
}
