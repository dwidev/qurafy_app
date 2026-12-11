import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/milestone_progress.dart';
import '../../domain/entities/milestone_trophy.dart';
import '../../domain/usecases/get_milestones_use_case.dart';
import 'milestone_state.dart';

@injectable
class MilestoneCubit extends Cubit<MilestoneState> {
  final GetMilestonesUseCase _getMilestones;

  /// Kode dari `newlyUnlocked` yang belum bisa diterapkan ke state.
  ///
  /// Disimpan selama state masih Initial/Loading/Error; saat [MilestoneLoaded]
  /// muncul, kode diterapkan tanpa request tambahan.
  final Set<String> _pendingCodes = {};

  MilestoneCubit(this._getMilestones) : super(const MilestoneInitial());

  Future<void> load() async {
    emit(const MilestoneLoading());
    final result = await _getMilestones(const NoParams());
    result.fold(
      (failure) => emit(MilestoneError(failure.message, code: failure.code)),
      (progress) => emit(MilestoneLoaded(progress)),
    );
    _applyPendingCodes();
  }

  /// Menyisipkan kode lencana baru ke state yang sudah ada, di memori.
  ///
  /// Kode tak dikenal katalog lokal diabaikan. Bila state belum Loaded, kode
  /// ditahan sampai load berikutnya selesai.
  void mergeUnlockedCodes(Iterable<String> codes) {
    var added = false;
    for (final code in codes) {
      final trophy = milestoneTrophyByCode(code);
      if (trophy == null || !trophy.isSpecial) continue;
      if (_pendingCodes.add(code)) added = true;
    }
    if (added) _applyPendingCodes();
  }

  void _applyPendingCodes() {
    final current = state;
    if (current is! MilestoneLoaded || _pendingCodes.isEmpty) return;

    final existing = current.progress.unlockedSpecialCodes;
    final additions = <SpecialMilestone>[
      for (final trophy in kSpecialTrophies)
        if (trophy.code != null &&
            _pendingCodes.contains(trophy.code) &&
            !existing.contains(trophy.code))
          SpecialMilestone(code: trophy.code!, unlockedAt: DateTime.now()),
    ];
    _pendingCodes.clear();
    if (additions.isEmpty) return;

    final progress = current.progress;
    emit(
      MilestoneLoaded(
        MilestoneProgress(
          juzCompleted: progress.juzCompleted,
          completedJuz: progress.completedJuz,
          schedulesCompleted: progress.schedulesCompleted,
          khatamCount: progress.khatamCount,
          longestStreakDays: progress.longestStreakDays,
          specialUnlocked: [...progress.specialUnlocked, ...additions],
        ),
      ),
    );
  }
}
