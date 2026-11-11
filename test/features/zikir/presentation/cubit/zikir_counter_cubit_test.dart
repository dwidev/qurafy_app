import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/zikir/domain/entities/tasflow.dart';
import 'package:qurafy_app/features/zikir/presentation/cubit/zikir_counter_cubit.dart';

void main() {
  const flow = [
    TasflowStep(readingIndex: 0, target: 2),
    TasflowStep(readingIndex: 1, target: 1),
  ];

  test('hitungan bebas bertambah sampai target lalu tetap dihitung', () {
    final cubit = ZikirCounterCubit();

    expect(cubit.tap(), ZikirTapResult.counted);
    expect(cubit.state.count, 1);

    cubit.selectTarget(0);
    for (var i = 1; i < 33; i++) {
      cubit.tap();
    }
    expect(cubit.state.count, 33);
    expect(cubit.state.isReached, isTrue);
  });

  test('ketukan yang tepat mencapai target memberi hasil targetReached', () {
    final cubit = ZikirCounterCubit();

    for (var i = 1; i < 33; i++) {
      expect(cubit.tap(), ZikirTapResult.counted);
    }
    expect(cubit.tap(), ZikirTapResult.targetReached);

    expect(cubit.tap(), ZikirTapResult.counted);
    expect(cubit.state.count, 34);
  });

  test('langkah selesai pindah bacaan dan mereset hitungan', () {
    final cubit = ZikirCounterCubit()..applyFlow(flow);

    expect(cubit.tap(), ZikirTapResult.counted);
    expect(cubit.tap(), ZikirTapResult.stepCompleted);

    expect(cubit.state.tasflow.stepIndex, 1);
    expect(cubit.state.count, 0);
    expect(cubit.state.beadStep, 2);
    expect(cubit.state.reading.latin, 'Alhamdulillah');
  });

  test('langkah terakhir menuntaskan tasflow dan mengabaikan ketukan', () {
    final cubit = ZikirCounterCubit()..applyFlow(flow);

    cubit.tap();
    cubit.tap();
    cubit.tap();

    expect(cubit.state.isFlowFinished, isTrue);
    expect(cubit.state.count, 1);
    expect(cubit.tap(), ZikirTapResult.ignored);

    expect(cubit.state.beadStep, 3);

    cubit.reset();
    expect(cubit.state.tasflow.stepIndex, 0);
    expect(cubit.state.count, 0);
    expect(cubit.state.beadStep, 0);
    expect(cubit.state.isFlowFinished, isFalse);
  });

  test('ganti bacaan mengembalikan hitungan ke nol', () {
    final cubit = ZikirCounterCubit()..selectReading(0);

    cubit.tap();
    cubit.selectReading(2);

    expect(cubit.state.reading.latin, 'Allahu Akbar');
    expect(cubit.state.count, 0);
  });
}
