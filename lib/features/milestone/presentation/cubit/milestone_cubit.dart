import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/milestone_overlay.dart';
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

  /// Progres terbaru dari response sesi yang belum bisa diterapkan ke state.
  int _pendingJuz = 0;
  int _pendingSchedules = 0;
  int _pendingKhatam = 0;
  int _pendingStreak = 0;

  int _generation = 0;

  MilestoneCubit(this._getMilestones) : super(const MilestoneInitial());

  Future<void> load() async {
    final generation = ++_generation;
    emit(const MilestoneLoading());
    final result = await _getMilestones(const NoParams());
    if (generation != _generation) return;
    result.fold(
      (failure) => emit(MilestoneError(failure.message, code: failure.code)),
      (progress) => emit(MilestoneLoaded(progress)),
    );
    _applyPending();
  }

  /// Membuang state dan progres tertunda, mis. saat logout/ganti akun.
  void reset() {
    _generation++;
    _pendingCodes.clear();
    _pendingJuz = 0;
    _pendingSchedules = 0;
    _pendingKhatam = 0;
    _pendingStreak = 0;
    if (!isClosed) emit(const MilestoneInitial());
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
    if (added) _applyPending();
  }

  /// Menerapkan blok `milestone` dari response sesi/schedule selesai agar
  /// kartu Pencapaian di Pengaturan ikut berubah tanpa restart aplikasi.
  void applyOverlay(MilestoneOverlay overlay) {
    mergeUnlockedCodes(overlay.newlyUnlocked);
    if (overlay.juzCompleted > _pendingJuz) {
      _pendingJuz = overlay.juzCompleted;
    }
    if (overlay.schedulesCompleted > _pendingSchedules) {
      _pendingSchedules = overlay.schedulesCompleted;
    }
    if (overlay.khatamCount > _pendingKhatam) {
      _pendingKhatam = overlay.khatamCount;
    }
    if (overlay.longestStreakDays > _pendingStreak) {
      _pendingStreak = overlay.longestStreakDays;
    }
    _applyPending();
  }

  void _applyPending() {
    final current = state;
    if (current is! MilestoneLoaded) return;

    final progress = current.progress;
    final hasPendingCounts =
        _pendingJuz > 0 ||
        _pendingSchedules > 0 ||
        _pendingKhatam > 0 ||
        _pendingStreak > 0;
    if (_pendingCodes.isEmpty && !hasPendingCounts) return;

    final existing = progress.unlockedSpecialCodes;
    final additions = <SpecialMilestone>[
      for (final trophy in kSpecialTrophies)
        if (trophy.code != null &&
            _pendingCodes.contains(trophy.code) &&
            !existing.contains(trophy.code))
          SpecialMilestone(code: trophy.code!, unlockedAt: DateTime.now()),
    ];
    final juz = _pendingJuz > progress.juzCompleted
        ? _pendingJuz
        : progress.juzCompleted;
    final schedules = _pendingSchedules > progress.schedulesCompleted
        ? _pendingSchedules
        : progress.schedulesCompleted;
    final khatam = _pendingKhatam > progress.khatamCount
        ? _pendingKhatam
        : progress.khatamCount;
    final streak = _pendingStreak > progress.longestStreakDays
        ? _pendingStreak
        : progress.longestStreakDays;

    _pendingCodes.clear();
    _pendingJuz = 0;
    _pendingSchedules = 0;
    _pendingKhatam = 0;
    _pendingStreak = 0;

    if (additions.isEmpty &&
        juz == progress.juzCompleted &&
        schedules == progress.schedulesCompleted &&
        khatam == progress.khatamCount &&
        streak == progress.longestStreakDays) {
      return;
    }

    emit(
      MilestoneLoaded(
        MilestoneProgress(
          juzCompleted: juz,
          completedJuz: progress.completedJuz,
          schedulesCompleted: schedules,
          khatamCount: khatam,
          longestStreakDays: streak,
          specialUnlocked: [...progress.specialUnlocked, ...additions],
        ),
      ),
    );
  }
}
