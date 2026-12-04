import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/design_system/theme.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/widgets/qf_native_confirm_dialog.dart';

import '../../../domain/entities/khatam_group.dart';
import '../../bloc/group_detail/group_detail_bloc.dart';

/// Overlay penutup saat layar Detail grup berstatus `completed`.
///
/// Muncul sekali per kunjungan layar Detail (D11). Blocking: backdrop dan back
/// sistem ditahan sampai pengguna memilih "Lihat statistik" atau "Selesai".
/// Statistik dibuka di atas overlay, jadi saat kembali tombol "Selesai" masih
/// tersedia (D12).
class GroupCompletionGate extends StatefulWidget {
  final Widget child;

  /// Dipanggil setelah overlay ditutup lewat "Selesai". Pemanggil yang
  /// menentukan tujuan: tab memuat ulang grup aktif, rute tautan langsung
  /// kembali ke daftar.
  final VoidCallback onFinished;

  const GroupCompletionGate({
    super.key,
    required this.child,
    required this.onFinished,
  });

  @override
  State<GroupCompletionGate> createState() => _GroupCompletionGateState();
}

class _GroupCompletionGateState extends State<GroupCompletionGate> {
  /// Sekali per kunjungan: rebuild akibat progres/refresh tidak memunculkan
  /// overlay kedua.
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    // BlocListener tidak memanggil listener untuk state yang sudah ada saat ia
    // dipasang. Gate bisa lahir setelah Detail selesai dimuat (mis. dibuka dari
    // riwayat), jadi periksa state saat ini sekali di frame pertama.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeShow(context.read<GroupDetailBloc>().state);
    });
  }

  void _maybeShow(GroupDetailState state) {
    if (_shown || state.isLoading) return;

    final group = state.group;
    if (group == null || group.status != KhatamGroupStatus.completed) return;

    _shown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _show(context, group);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GroupDetailBloc, GroupDetailState>(
      listener: (context, state) => _maybeShow(state),
      child: widget.child,
    );
  }

  Future<void> _show(BuildContext context, KhatamGroup group) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: context.l10n.khatamGroupGroupComplete,
      // Sama dengan overlay milestone & jadwal personal selesai.
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (dialogContext, _, _) => PopScope(
        canPop: false,
        child: _CompletionCard(
          group: group,
          onOpenStats: () => _openStats(dialogContext, group),
          onFinish: () {
            Navigator.of(dialogContext).pop();
            widget.onFinished();
          },
          onDelete: group.viewerIsHost
              ? () => _confirmDelete(dialogContext)
              : null,
        ),
      ),
      transitionBuilder: (context, animation, _, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 8.0 * curve.value,
            sigmaY: 8.0 * curve.value,
          ),
          child: FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curve),
              child: child,
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext dialogContext) async {
    final bloc = context.read<GroupDetailBloc>();
    final l10n = dialogContext.l10n;
    final confirmed = await QfNativeConfirmDialog.show(
      context: dialogContext,
      title: l10n.khatamGroupDeleteGroupTitle,
      message: l10n.khatamGroupDeleteHistoryBody,
      confirmLabel: l10n.khatamGroupDelete,
      isDestructive: true,
    );
    if (confirmed != true || !dialogContext.mounted) return;

    // Tutup overlay dulu; GroupDetailView mendengarkan `deleted` lalu
    // menampilkan snackbar dan mengarahkan pemanggil (tab/daftar).
    Navigator.of(dialogContext).pop();
    bloc.add(const DeleteGroup());
  }

  void _openStats(BuildContext context, KhatamGroup group) {
    context.push(
      '${AppRouter.khatamGroupDetailPath}/${group.id}/'
      '${AppRouter.khatamGroupAnalyticsSegment}'
      '?groupName=${Uri.encodeComponent(group.name)}'
      '&mode=${group.mode.wireValue}'
      '&members=${group.memberCount}'
      '&host=${group.viewerIsHost ? 1 : 0}'
      '&reveal=1'
      '&startDate=${_isoDate(group.startDate)}'
      '&targetDate=${_isoDate(group.targetDate)}',
    );
  }
}

class _CompletionCard extends StatelessWidget {
  final KhatamGroup group;
  final VoidCallback onOpenStats;
  final VoidCallback onFinish;

  /// Hanya host: hapus permanen grup dari overlay (D13).
  final VoidCallback? onDelete;

  const _CompletionCard({
    required this.group,
    required this.onOpenStats,
    required this.onFinish,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final light = Colors.white;

    return Material(
      color: Colors.transparent,
      // Overlay selalu gelap; paksa tema gelap agar token teks/aksen konsisten
      // (pola yang sama dengan overlay jadwal personal selesai).
      child: Theme(
        data: QurafyTheme.dark,
        child: Builder(
          builder: (context) {
            final colors = context.colors;
            final typography = context.typography;
            final l10n = context.l10n;
            final isFull = group.collectiveProgressPercent >= 100;

            return SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space6,
                    vertical: QurafySpacing.space5,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 104.0,
                            height: 104.0,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: light.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: light.withValues(alpha: 0.10),
                                width: 1.0,
                              ),
                            ),
                            child: const Text(
                              '🎉',
                              style: TextStyle(fontSize: 52.0),
                            ),
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space6),
                        Text(
                          isFull
                              ? l10n.khatamGroupKhatamComplete
                              : l10n.khatamGroupGroupEnded,
                          textAlign: TextAlign.center,
                          style: typography.heading.copyWith(
                            fontSize: 24.0,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space2),
                        Text(
                          group.name,
                          textAlign: TextAlign.center,
                          style: typography.body.copyWith(
                            fontSize: 13.0,
                            height: 1.5,
                            color: colors.muted,
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space6),
                        Row(
                          children: [
                            Expanded(
                              child: _Stat(
                                value: '${group.collectiveProgressPercent}%',
                                label: l10n.khatamGroupProgress,
                              ),
                            ),
                            _Divider(color: light.withValues(alpha: 0.12)),
                            Expanded(
                              child: _Stat(
                                value: '${group.memberCount}',
                                label: l10n.khatamGroupMembers,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: QurafySpacing.space8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _OverlayAction(
                              label: l10n.khatamGroupViewStats,
                              onTap: onOpenStats,
                            ),
                            Container(
                              width: 1.0,
                              height: 20.0,
                              color: light.withValues(alpha: 0.16),
                            ),
                            _OverlayAction(
                              label: l10n.khatamGroupDone,
                              icon: LucideIcons.check,
                              onTap: onFinish,
                              emphasized: true,
                            ),
                          ],
                        ),
                        if (onDelete != null) ...[
                          const SizedBox(height: QurafySpacing.space4),
                          Center(
                            child: _OverlayAction(
                              label: l10n.khatamGroupDeletePermanent,
                              icon: LucideIcons.trash2,
                              onTap: onDelete!,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Satu angka ringkas di dalam overlay capaian.
class _Stat extends StatelessWidget {
  final String value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.body.copyWith(
            fontSize: 18.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          label,
          style: typography.caption.copyWith(
            fontSize: 11.5,
            color: colors.muted,
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  final Color color;

  const _Divider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1.0, height: 28.0, color: color);
  }
}

/// Aksi teks polos di baris bawah overlay: pilihan berdampingan dengan pemisah
/// tipis, bukan dua tombol lebar.
class _OverlayAction extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool emphasized;

  const _OverlayAction({
    required this.label,
    required this.onTap,
    this.icon,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final color = emphasized ? colors.ink : colors.muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space3,
          vertical: QurafySpacing.space2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16.0, color: color),
              const SizedBox(width: 6.0),
            ],
            Text(
              label,
              style: typography.label.copyWith(
                color: color,
                fontSize: 13.0,
                fontWeight: emphasized ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Format query tanggal `YYYY-MM-DD` (nilai kosong untuk null).
String _isoDate(DateTime? date) {
  if (date == null) return '';
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
