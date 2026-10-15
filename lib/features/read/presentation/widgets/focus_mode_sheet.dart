import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_flags.dart';
import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_info_dialog.dart';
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
    return Material(
      color: colors.paper,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.edge,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),

                // Kepala: judul + subjudul.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isResume ? 'Lanjutkan Membaca' : 'Mulai Membaca',
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 19.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      widget.isResume
                          ? 'Lanjutkan target bacaan dari titik terakhirmu.'
                          : 'Pilih cara membaca, lalu mulai sesi bacaanmu.',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: QurafySpacing.space5),

                // ── Kartu 1: target bacaan (informasi) ─────────────
                _TargetCard(
                  dayNumber: widget.dayNumber,
                  targetTitle: widget.targetTitle,
                  estimatedReading: widget.estimatedReading,
                  isResume: widget.isResume,
                ),
                const SizedBox(height: QurafySpacing.space4),

                // ── Kartu 2: metode membaca (keputusan) ─────────────
                _SectionLabel('Metode membaca'),
                const SizedBox(height: QurafySpacing.space3),
                _SegmentedControl(
                  options: [
                    _SegmentOption(
                      icon: LucideIcons.smartphone,
                      label: 'Baca di App',
                      isSelected: !_isPhysical,
                      onTap: () => setState(() => _isPhysical = false),
                      infoTitle: 'Baca di App',
                      infoSections: const [
                        QfInfoSection(
                          'Baca langsung dari mushaf digital di dalam aplikasi '
                          'dengan teks Arab, terjemahan, dan audio qari.',
                        ),
                        QfInfoSection(
                          'Durasi fokus tercatat otomatis dan masuk ke '
                          'statistik harian bacaanmu.',
                          heading: 'Waktu fokus',
                        ),
                        QfInfoSection(
                          'Posisi bacaan otomatis tersimpan. Kamu bisa menunda '
                          'kapan saja, dan sesi akan otomatis tercatat — saat '
                          'kembali, bacaan dilanjutkan tepat dari sesi terakhir.',
                          heading: 'Lanjut otomatis',
                        ),
                        QfInfoSection(
                          'Cocok saat kamu tidak membawa mushaf dan tetap '
                          'ingin menyelesaikan target khatam — pas untuk kamu '
                          'yang sering bepergian.',
                          heading: 'Kapan memilih ini',
                        ),
                      ],
                    ),
                    _SegmentOption(
                      icon: LucideIcons.bookOpen,
                      label: 'Al-Quran Fisik',
                      isSelected: _isPhysical,
                      onTap: () => setState(() => _isPhysical = true),
                      infoTitle: 'Al-Quran Fisik',
                      infoSections: const [
                        QfInfoSection(
                          'Baca dari Al-Quran fisik kesayanganmu, bukan dari '
                          'layar.',
                        ),
                        QfInfoSection(
                          'Durasi fokus tetap tercatat ke statistik harianmu, '
                          'tetapi tidak membuat sesi bacaan — timer hanya '
                          'menghitung berapa lama kamu membaca.',
                          heading: 'Waktu fokus',
                        ),
                        QfInfoSection(
                          'Cocok bila kamu ingin mengurangi waktu layar atau '
                          'membaca bersama mushaf keluarga.',
                          heading: 'Kapan memilih ini',
                        ),
                      ],
                    ),
                  ],
                ),

                // Blok Focus Mode hanya dirender saat fitur kunci
                // aplikasi menyala (D-AD-3).
                if (FeatureFlags.focusLockEnabled) ...[
                  const SizedBox(height: QurafySpacing.space4),
                  _FocusModeCard(
                    isFocusMode: _isFocusMode,
                    isPhysical: _isPhysical,
                    onToggle: (val) => setState(() => _isFocusMode = val),
                    buildFocusLockRow: _buildFocusLockRow,
                  ),
                ],

                const SizedBox(height: QurafySpacing.space6),

                // Primary Confirm Button
                BlocBuilder<FocusLockBloc, FocusLockState>(
                  builder: (context, state) {
                    final ready = state is FocusLockReady ? state : null;
                    final isBlocked = _isStartBlocked(ready);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QfButton(
                          onPressed: isBlocked
                              ? null
                              : () {
                                  Navigator.pop(context);
                                  widget.onStart(
                                    _isPhysical,
                                    _effectiveFocusMode,
                                  );
                                },
                          variant: QfButtonVariant.dark,
                          size: QfButtonSize.lg,
                          expand: true,
                          label: widget.isResume
                              ? 'Lanjutkan Membaca'
                              : 'Mulai Membaca',
                        ),
                        if (isBlocked) ...[
                          const SizedBox(height: QurafySpacing.space3),
                          _InlineNote(text: _startBlockedCopy),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Platform dipakai untuk memilih salinan status izin: Android meminta izin
  /// overlay, iOS meminta Screen Time.
  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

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
  String get _startBlockedCopy => _isAndroid
      ? 'Izinkan Kunci Aplikasi dulu supaya aplikasi lain benar-benar terkunci, atau matikan Focus Mode untuk membaca tanpa kunci.'
      : 'Pilih aplikasi yang dikunci dulu, atau matikan Focus Mode untuk membaca tanpa kunci.';

  /// Nilai Focus Mode yang benar-benar dikirim ke sesi.
  bool get _effectiveFocusMode => FeatureFlags.focusLockEnabled && _isFocusMode;

  /// Baris kedua di dalam kartu: status Kunci Aplikasi.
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
              color: isArmed ? colors.ink : colors.muted,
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
                      fontWeight: FontWeight.w600,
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
                  disabledForegroundColor: colors.muted,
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

  /// Tombolnya selalu ada selama statusnya sudah terbaca.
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

  /// Status satu baris di bawah judul.
  String _focusLockSubtitle(FocusLockState state, FocusLockReady? ready) {
    if (state is FocusLockFailure) return state.message;
    if (ready == null) return 'Memeriksa status kunci...';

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

/// Kartu putih lembut ber-radius 20 dengan bayangan sangat halus — bahasa
/// visual "clean & modern" yang sama dengan `_FormCard` di form Khatam.
class _SoftCard extends StatelessWidget {
  final Widget child;

  const _SoftCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Label section kecil (small caps) — memisahkan kelompok informasi tanpa
/// mengangkatnya setara judul.
class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      text,
      style: typography.caption.copyWith(
        color: colors.muted,
        fontSize: 12.0,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Kartu target bacaan — badge hari (jika ada), judul target, dan estimasi
/// waktu di ujung kanan.
class _TargetCard extends StatelessWidget {
  final int? dayNumber;
  final String? targetTitle;
  final String? estimatedReading;
  final bool isResume;

  const _TargetCard({
    required this.dayNumber,
    required this.targetTitle,
    required this.estimatedReading,
    required this.isResume,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return _SoftCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (dayNumber != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
              child: Text(
                'Hari ke-$dayNumber',
                style: typography.caption.copyWith(
                  color: colors.accent,
                  fontSize: 11.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  targetTitle ?? 'Al-Baqarah 1 → 10',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  isResume
                      ? 'Lanjutkan target'
                      : (dayNumber != null
                          ? 'Target hari ini'
                          : 'Target bacaan'),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
          ),
          if (estimatedReading != null) ...[
            const SizedBox(width: QurafySpacing.space3),
            Icon(LucideIcons.clock, color: colors.muted, size: 14),
            const SizedBox(width: 4.0),
            Text(
              '~$estimatedReading',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Segmented control untuk pilihan media baca — satu track `edgeSoft` dengan
/// indikator putih yang **meluncur** halus mengikuti pilihan aktif (pola yang
/// sama dengan `DatePeriodTabs`), bukan sekadar berubah warna di tempat.
class _SegmentedControl extends StatelessWidget {
  final List<_SegmentOption> options;

  const _SegmentedControl({required this.options});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final currentIndex = options.indexWhere((o) => o.isSelected).clamp(
      0,
      options.length - 1,
    );

    return Container(
      height: 44.0,
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / options.length;
          final alignX = options.length == 1
              ? 0.0
              : (currentIndex / (options.length - 1)) * 2 - 1;

          return Stack(
            children: [
              AnimatedAlign(
                alignment: Alignment(alignX, 0.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeInOutCubic,
                child: Container(
                  width: segmentWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                    border: Border.all(color: colors.edge, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(options.length, (index) {
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: options[index].onTap,
                      child: options[index],
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Satu segmen di dalam [_SegmentedControl]. Saat aktif, di ujung kanan muncul
/// ikon info hijau yang bisa ditekan untuk membuka penjelasan metode baca ini
/// lewat [QfInfoDialog].
class _SegmentOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final String infoTitle;
  final List<QfInfoSection> infoSections;

  const _SegmentOption({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.infoTitle,
    required this.infoSections,
  });

  void _showInfo(BuildContext context) {
    QfInfoDialog.show(
      context: context,
      title: infoTitle,
      icon: icon,
      sections: infoSections,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? colors.ink : colors.muted,
            size: 17,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.label.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? colors.ink : colors.muted,
              ),
            ),
          ),
          if (isSelected) ...[
            const SizedBox(width: 6),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showInfo(context),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  LucideIcons.info,
                  color: colors.accent,
                  size: 14,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kartu Focus Mode + kunci aplikasi dalam satu blok. Kedua baris saling
/// bergantung, jadi disatukan supaya terbaca sebagai satu keputusan.
class _FocusModeCard extends StatelessWidget {
  final bool isFocusMode;
  final bool isPhysical;
  final ValueChanged<bool> onToggle;
  final Widget Function() buildFocusLockRow;

  const _FocusModeCard({
    required this.isFocusMode,
    required this.isPhysical,
    required this.onToggle,
    required this.buildFocusLockRow,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isFocusMode ? LucideIcons.lock : LucideIcons.unlock,
                    color: isFocusMode ? colors.ink : colors.muted,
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
                            fontWeight: FontWeight.w600,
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
                    value: isFocusMode,
                    activeThumbColor: colors.accent,
                    activeTrackColor: colors.accentSoft,
                    onChanged: onToggle,
                  ),
                ],
              ),
              if (isFocusMode) ...[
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
                buildFocusLockRow(),
              ],
            ],
          ),
        ),
        AnimatedSize(
          duration: QurafyTheme.motionFast,
          child: isFocusMode
              ? Padding(
                  padding: const EdgeInsets.only(
                    top: QurafySpacing.space3,
                    left: QurafySpacing.space1,
                    right: QurafySpacing.space1,
                  ),
                  child: _InlineNote(
                    text: isPhysical
                        ? 'Aplikasi lain di perangkat akan terkunci sampai target membaca selesai. Keluar lebih awal tetap bisa lewat dialog konfirmasi.'
                        : 'Aplikasi lain di perangkat akan terkunci selama sesi baca ini berlangsung.',
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Catatan kecil dengan ikon info di kiri — dipakai untuk pesan peringatan dan
/// alasan tombol mati, supaya bentuknya seragam.
class _InlineNote extends StatelessWidget {
  final String text;

  const _InlineNote({required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.0),
          child: Icon(LucideIcons.info, color: colors.muted, size: 14),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.0,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
