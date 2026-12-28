import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../domain/entities/milestone_trophy.dart';
import '../cubit/milestone_cubit.dart';
import '../cubit/milestone_state.dart';
import 'milestone_preview_card.dart';

/// Kartu ringkas Pencapaian di layar Pengaturan, disambungkan ke
/// `GET /api/v1/milestones` (§13.2).
///
/// Selama memuat, ruang kartu diisi skeleton dengan tinggi yang sama supaya
/// tata letak tidak melompat. Saat gagal, kartu disembunyikan — pengaturan
/// tetap bisa dipakai tanpa menunggu data pencapaian.
class MilestonePreviewHost extends StatefulWidget {
  final VoidCallback? onSeeAll;

  const MilestonePreviewHost({super.key, this.onSeeAll});

  @override
  State<MilestonePreviewHost> createState() => _MilestonePreviewHostState();
}

class _MilestonePreviewHostState extends State<MilestonePreviewHost> {
  MilestoneCubit? _cubit;
  StreamSubscription<List<String>>? _codesSubscription;
  EntitlementCubit? _entitlementCubit;
  bool _loadRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cubit = context.read<MilestoneCubit>();
    if (identical(_cubit, cubit)) return;
    _cubit = cubit;
    _loadRequested = false;

    final entitlementCubit = context.read<EntitlementCubit?>();
    if (!identical(_entitlementCubit, entitlementCubit)) {
      _codesSubscription?.cancel();
      _entitlementCubit = entitlementCubit;
      _codesSubscription = entitlementCubit?.newlyUnlockedCodes.listen(
        cubit.mergeUnlockedCodes,
      );
    }

    if (!_loadRequested &&
        cubit.state is MilestoneInitial &&
        _isAuthenticated()) {
      _loadRequested = true;
      cubit.load();
    }
  }

  /// Hanya muat milestone saat sesi aktif. Saat logout `AuthBloc` menjadi
  /// `Unauthenticated`/`AuthLoading` sebelum token dihapus; reset
  /// [MilestoneCubit] tidak boleh memicu `load()` lagi agar tidak ada request
  /// yang terlanjur dikirim tanpa token (401).
  bool _isAuthenticated() {
    return context.read<AuthBloc>().state is Authenticated;
  }

  @override
  void dispose() {
    _codesSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MilestoneCubit>();
    return BlocConsumer<MilestoneCubit, MilestoneState>(
      listener: (context, state) {
        // Reset saat logout/ganti akun mengembalikan state ke Initial; muat
        // ulang supaya angka akun baru tidak menunggu layar dibuka ulang.
        if (state is MilestoneInitial && _isAuthenticated()) {
          _loadRequested = true;
          cubit.load();
        }
      },
      builder: (context, state) {
        if (state is MilestoneInitial || state is MilestoneLoading) {
          return const _MilestonePreviewSkeleton();
        }
        if (state is! MilestoneLoaded) return const SizedBox.shrink();

        final progress = state.progress;
        final unlockedCodes = progress.unlockedSpecialCodes;
        final unlockedTitles = {
          for (final trophy in kSpecialTrophies)
            if (trophy.code != null && unlockedCodes.contains(trophy.code))
              trophy.title,
        };

        return MilestonePreviewCard(
          juzCompleted: progress.juzCompleted,
          schedulesCompleted: progress.schedulesCompleted,
          khatamCount: progress.khatamCount,
          currentStreak: progress.longestStreakDays,
          unlockedSpecialTitles: unlockedTitles,
          onSeeAll: widget.onSeeAll,
        );
      },
    );
  }
}

/// Kerangka kartu dengan bentuk yang sama seperti isinya — judul, subjudul,
/// empat lencana, dan labelnya — supaya tinggi kartu tidak melompat.
class _MilestonePreviewSkeleton extends StatelessWidget {
  const _MilestonePreviewSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QfSkeleton(width: 96, height: 16),
                  SizedBox(height: 4),
                  QfSkeleton(width: 196, height: 12),
                ],
              ),
            ),
            const QfSkeleton(width: 64, height: 12),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3 + 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 4; i++)
              const Expanded(
                child: Column(
                  children: [
                    QfSkeleton.circle(size: 48),
                    SizedBox(height: QurafySpacing.space2),
                    QfSkeleton(width: 34, height: 11),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
