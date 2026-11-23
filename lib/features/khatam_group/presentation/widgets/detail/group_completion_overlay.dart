import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/widgets/buttons/qf_button.dart';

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
  Widget build(BuildContext context) {
    return BlocListener<GroupDetailBloc, GroupDetailState>(
      listenWhen: (_, state) =>
          !_shown &&
          !state.isLoading &&
          state.group?.status == KhatamGroupStatus.completed,
      listener: (context, state) {
        final group = state.group;
        if (group == null) return;

        _shown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _show(context, group);
        });
      },
      child: widget.child,
    );
  }

  Future<void> _show(BuildContext context, KhatamGroup group) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Grup selesai',
      barrierColor: context.colors.ink.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) => PopScope(
        canPop: false,
        child: _CompletionCard(
          group: group,
          onOpenStats: () => _openStats(dialogContext, group),
          onFinish: () {
            Navigator.of(dialogContext).pop();
            widget.onFinished();
          },
        ),
      ),
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  void _openStats(BuildContext context, KhatamGroup group) {
    context.push(
      '${AppRouter.khatamGroupDetailPath}/${group.id}/'
      '${AppRouter.khatamGroupAnalyticsSegment}'
      '?groupName=${Uri.encodeComponent(group.name)}'
      '&mode=${group.mode.wireValue}'
      '&members=${group.memberCount}'
      '&host=${group.viewerIsHost ? 1 : 0}',
    );
  }
}

class _CompletionCard extends StatelessWidget {
  final KhatamGroup group;
  final VoidCallback onOpenStats;
  final VoidCallback onFinish;

  const _CompletionCard({
    required this.group,
    required this.onOpenStats,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isFull = group.collectiveProgressPercent >= 100;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space6,
          vertical: QurafySpacing.space8,
        ),
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
            side: BorderSide(color: colors.edgeSoft, width: 1.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(QurafySpacing.space6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44.0,
                  height: 44.0,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.partyPopper,
                    size: 22.0,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                Text(
                  isFull ? 'Grup ini sudah tuntas' : 'Grup ini sudah berakhir',
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 21.0,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  isFull
                      ? 'Seluruh porsi grup ini sudah dibaca bersama. '
                            'Alhamdulillah — tak ada yang perlu dikejar lagi.'
                      : '${group.collectiveProgressPercent}% porsi sudah '
                            'dibaca bersama. Sisa porsi tidak lagi bisa dikejar.',
                  style: typography.body.copyWith(
                    color: colors.muted,
                    fontSize: 14.0,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space6),
                QfButton(
                  label: 'Lihat statistik',
                  icon: LucideIcons.chartNoAxesColumn,
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.md,
                  expand: true,
                  onPressed: onOpenStats,
                ),
                const SizedBox(height: QurafySpacing.space2),
                QfButton(
                  label: 'Selesai',
                  variant: QfButtonVariant.primary,
                  size: QfButtonSize.md,
                  expand: true,
                  onPressed: onFinish,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
