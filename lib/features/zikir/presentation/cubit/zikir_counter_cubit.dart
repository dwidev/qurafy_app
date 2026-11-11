import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/tasflow.dart';
import 'zikir_counter_state.dart';

/// Hasil satu ketukan pada bentangan tasbih. Layar memakainya untuk memilih
/// getaran dan animasi yang tepat.
enum ZikirTapResult {
  /// Tasflow sudah tuntas; ketukan diabaikan.
  ignored,
  counted,

  /// Ketukan tepat mencapai target pada hitungan bebas, bukan Tasflow.
  targetReached,
  stepCompleted,
  flowFinished,
}

/// Logika penghitung zikir: hitungan bebas, target, dan perpindahan langkah
/// Tasflow. Semua aturan hidup di sini supaya layar tinggal menggambar.
@injectable
class ZikirCounterCubit extends Cubit<ZikirCounterState> {
  ZikirCounterCubit() : super(const ZikirCounterState());

  void selectTarget(int index) {
    emit(state.copyWith(targetIndex: index));
  }

  /// Berganti bacaan mengembalikan hitungan ke nol karena angka lama milik
  /// bacaan sebelumnya.
  void selectReading(int index) {
    emit(state.copyWith(readingIndex: index, count: 0, beadStep: 0));
  }

  void applyFlow(List<TasflowStep> steps) {
    emit(state.copyWith(tasflow: Tasflow(steps: steps), count: 0, beadStep: 0));
  }

  /// Mengulang dari langkah pertama tanpa mematikan Tasflow.
  void reset() {
    emit(
      state.copyWith(count: 0, beadStep: 0, tasflow: state.tasflow.restart()),
    );
  }

  ZikirTapResult tap() {
    if (state.isFlowFinished) return ZikirTapResult.ignored;

    if (state.isFlowActive && state.count + 1 >= state.target) {
      final isLast = state.tasflow.stepIndex == state.tasflow.steps.length - 1;

      emit(
        state.copyWith(
          count: isLast ? state.target : 0,
          beadStep: state.beadStep + 1,
          tasflow: state.tasflow.advance(),
        ),
      );

      return isLast
          ? ZikirTapResult.flowFinished
          : ZikirTapResult.stepCompleted;
    }

    final nextCount = state.count + 1;
    emit(state.copyWith(count: nextCount, beadStep: state.beadStep + 1));

    return nextCount == state.target
        ? ZikirTapResult.targetReached
        : ZikirTapResult.counted;
  }
}
