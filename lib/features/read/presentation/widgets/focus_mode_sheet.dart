import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_flags.dart';
import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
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

    // Tidak ada lagi layar pemilihan aplikasi milik Qurafy: Android mengunci
    // semua aplikasi lain sekaligus, jadi baris ini hanya mengurus izin overlay
    // di sana dan pemilihan aplikasi sistem di iOS (D-AD-3).
    return Container(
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
                          if (widget.dayNumber != null) ...[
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
                                'HARI KE-${widget.dayNumber}',
                                style: typography.caption.copyWith(
                                  color: colors.accent,
                                  fontSize: 9.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            widget.isResume
                                ? 'LANJUTKAN TARGET'
                                : (widget.dayNumber != null
                                    ? 'TARGET HARI INI'
                                    : 'TARGET BACAAN'),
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
                    if (widget.estimatedReading != null) ...[
                      Icon(LucideIcons.clock, color: colors.muted, size: 14),
                      const SizedBox(width: 4),
                    ],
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
                      color: !_isPhysical ? colors.accentSoft : colors.surface,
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
          //
          // Tombol ini ikut menunggu izin kunci aplikasi: Focus Mode yang menyala
          // tanpa izin hanya janji kosong — aplikasi lain tidak terkunci dan
          // overlay tidak pernah muncul. Sesi biasa, artinya Focus Mode yang
          // dimatikan user, tidak menuntut izin apa pun dan tombolnya menyala
          // seperti biasa.
          BlocBuilder<FocusLockBloc, FocusLockState>(
            builder: (context, state) {
              final ready = state is FocusLockReady ? state : null;
              final isBlocked = _isStartBlocked(ready);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isBlocked
                          ? null
                          : () {
                              Navigator.pop(context);
                              widget.onStart(_isPhysical, _effectiveFocusMode);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.ink,
                        foregroundColor: colors.paper,
                        disabledBackgroundColor: colors.edgeSoft,
                        disabledForegroundColor: colors.muted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        widget.isResume ? 'Lanjutkan Membaca' : 'Mulai Membaca',
                        style: typography.body.copyWith(
                          color: isBlocked ? colors.muted : colors.paper,
                          fontWeight: FontWeight.bold,
                          fontSize: 15.0,
                        ),
                      ),
                    ),
                  ),
                  if (isBlocked) ...[
                    const SizedBox(height: QurafySpacing.space3),
                    Row(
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
                            _startBlockedCopy,
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 11.0,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  /// Platform dipakai untuk memilih salinan status izin: Android meminta izin
  /// overlay, iOS meminta Screen Time.
  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Peringatan di bawah saklar fokus. Kartu ini hanya dirender saat fitur
  /// kunci aplikasi menyala, jadi teksnya selalu menjanjikan penguncian.
  String get _focusModeWarning => _isPhysical
      ? 'Aplikasi lain di perangkat akan terkunci sampai target membaca selesai. Keluar lebih awal tetap bisa lewat dialog konfirmasi.'
      : 'Aplikasi lain di perangkat akan terkunci selama sesi baca ini berlangsung.';

  /// Benar kalau sesi tidak boleh dimulai karena izinnya belum ada.
  ///
  /// Dua keadaan tidak memblokir, dan keduanya disengaja: Focus Mode yang
  /// dimatikan (tidak ada yang dijanjikan, jadi tidak ada izin yang dibutuhkan),
  /// dan status yang belum terbaca — state `null` maupun `FocusLockFailure`
  /// tidak membuktikan izinnya tidak ada, dan memblokir di situ mengunci user
  /// dari sesi baca hanya karena satu pembacaan gagal.
  bool _isStartBlocked(FocusLockReady? ready) {
    if (!_effectiveFocusMode || ready == null) return false;

    return !focusLockIsArmed(
      isAndroid: _isAndroid,
      authStatus: ready.authStatus,
      hasSelection: ready.hasSelection,
    );
  }

  /// Alasan tombolnya mati, sekaligus jalan keluarnya.
  ///
  /// Jalan keluarnya disebut eksplisit: tanpa itu satu-satunya bacaan user
  /// adalah "tidak bisa mulai", padahal ia bisa membaca sekarang juga asal mau
  /// melepas Focus Mode.
  String get _startBlockedCopy => _isAndroid
      ? 'Izinkan Kunci Aplikasi dulu supaya aplikasi lain benar-benar terkunci, atau matikan Focus Mode untuk membaca tanpa kunci.'
      : 'Pilih aplikasi yang dikunci dulu, atau matikan Focus Mode untuk membaca tanpa kunci.';

  /// Nilai Focus Mode yang benar-benar dikirim ke sesi.
  ///
  /// Saat saklar rilis mati, blok Focus Mode tidak dirender sama sekali, jadi
  /// tidak boleh ada sesi fokus tersembunyi yang tidak bisa dimatikan user.
  bool get _effectiveFocusMode => FeatureFlags.focusLockEnabled && _isFocusMode;

  /// Baris kedua di dalam kartu: status Kunci Aplikasi.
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
        final isArmed =
            ready != null &&
            focusLockIsArmed(
              isAndroid: _isAndroid,
              authStatus: ready.authStatus,
              hasSelection: ready.hasSelection,
            );
        final actionLabel = _focusLockActionLabel(ready);
        final isActionEnabled = _isFocusLockActionEnabled(ready);
        final isLoading = state is FocusLockLoading;

        return Row(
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
            if (actionLabel != null) ...[
              const SizedBox(width: QurafySpacing.space2),
              TextButton(
                onPressed: (isLoading || !isActionEnabled)
                    ? null
                    : () => _onFocusLockAction(context),
                style: TextButton.styleFrom(
                  foregroundColor: colors.ink,
                  disabledForegroundColor: colors.accent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space2,
                    vertical: QurafySpacing.space2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: typography.caption.copyWith(
                    color: isLoading ? colors.faint : colors.ink,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Tombolnya selalu ada selama statusnya sudah terbaca: "Diizinkan" yang mati
  /// memberi bukti bahwa izinnya sudah dilihat, sedangkan tombol yang hilang
  /// tidak memberi apa pun. Di iOS tombolnya aktif terus karena pilihan aplikasi
  /// bisa diubah kapan saja.
  String? _focusLockActionLabel(FocusLockReady? ready) {
    if (ready == null) return null;

    if (_isAndroid) {
      return ready.authStatus == FocusLockAuthStatus.approved
          ? 'Diizinkan'
          : 'Izinkan';
    }

    return ready.isSelectionValid && !ready.hasSelection ? 'Pilih' : 'Atur';
  }

  bool _isFocusLockActionEnabled(FocusLockReady? ready) {
    if (ready == null) return false;
    if (!_isAndroid) return true;

    return ready.authStatus != FocusLockAuthStatus.approved;
  }

  void _onFocusLockAction(BuildContext context) {
    final bloc = context.read<FocusLockBloc>();

    // Android tidak punya pemilihan aplikasi: satu-satunya aksi di sini adalah
    // membuka Pengaturan izin overlay.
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

  /// Status satu baris di bawah judul. Sengaja pendek: baris ini berbagi ruang
  /// dengan tombol aksi di ujung kanan, jadi kalimat panjang langsung membuat
  /// kartu terlihat penuh.
  String _focusLockSubtitle(FocusLockState state, FocusLockReady? ready) {
    if (state is FocusLockFailure) return state.message;
    if (ready == null) return 'Memeriksa status kunci...';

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
