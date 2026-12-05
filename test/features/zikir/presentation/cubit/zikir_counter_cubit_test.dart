import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/features/zikir/domain/entities/tasflow.dart';
import 'package:qurafy_app/features/zikir/presentation/cubit/zikir_counter_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QurafyPreferenceStore> _store([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return QurafyPreferenceStore(await SharedPreferences.getInstance());
}

Future<ZikirCounterCubit> _cubit([QurafyPreferenceStore? store]) async {
  return ZikirCounterCubit(store ?? await _store());
}

void main() {
  const flow = [
    TasflowStep(readingIndex: 0, target: 2),
    TasflowStep(readingIndex: 1, target: 1),
  ];

  test('hitungan bebas bertambah sampai target lalu tetap dihitung', () async {
    final cubit = await _cubit();

    expect(cubit.tap(), ZikirTapResult.counted);
    expect(cubit.state.count, 1);

    cubit.selectTarget(0);
    for (var i = 1; i < 33; i++) {
      cubit.tap();
    }
    expect(cubit.state.count, 33);
    expect(cubit.state.isReached, isTrue);
  });

  test(
    'ketukan yang tepat mencapai target memberi hasil targetReached',
    () async {
      final cubit = await _cubit();

      for (var i = 1; i < 33; i++) {
        expect(cubit.tap(), ZikirTapResult.counted);
      }
      expect(cubit.tap(), ZikirTapResult.targetReached);

      expect(cubit.tap(), ZikirTapResult.counted);
      expect(cubit.state.count, 34);
    },
  );

  test('langkah selesai pindah bacaan dan mereset hitungan', () async {
    final cubit = await _cubit();
    cubit.applyFlow(flow);

    expect(cubit.tap(), ZikirTapResult.counted);
    expect(cubit.tap(), ZikirTapResult.stepCompleted);

    expect(cubit.state.tasflow.stepIndex, 1);
    expect(cubit.state.count, 0);
    expect(cubit.state.beadStep, 2);
    expect(cubit.state.reading.latin, 'Alhamdulillah');
  });

  test(
    'langkah terakhir menuntaskan tasflow dan mengabaikan ketukan',
    () async {
      final cubit = await _cubit();
      cubit.applyFlow(flow);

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
    },
  );

  test('ganti bacaan mengembalikan hitungan ke nol', () async {
    final cubit = await _cubit();
    cubit.selectReading(0);

    cubit.tap();
    cubit.selectReading(2);

    expect(cubit.state.reading.latin, 'Allahu Akbar');
    expect(cubit.state.count, 0);
  });

  test('memulihkan hitungan, bacaan, target, dan langkah tasflow', () async {
    final store = await _store();
    final first = await _cubit(store);
    first.applyFlow(flow);

    first.tap();
    first.tap();
    first.tap();
    await first.close();

    final restored = await _cubit(store);

    expect(restored.state.tasflow.steps, flow);
    expect(restored.state.tasflow.stepIndex, 1);
    expect(restored.state.count, 1);
    expect(restored.state.beadStep, 3);
    expect(restored.state.reading.latin, 'Alhamdulillah');
  });

  test('banyak ketukan cepat ditulis sekali setelah jeda debounce', () async {
    final store = await _store();
    final cubit = await _cubit(store);

    for (var i = 0; i < 5; i++) {
      cubit.tap();
    }

    expect(cubit.state.count, 5);
    expect(store.read<String>(ZikirCounterCubit.storageKey), isNull);

    await Future<void>.delayed(
      ZikirCounterCubit.writeDelay + const Duration(milliseconds: 100),
    );

    final saved = jsonDecode(store.read<String>(ZikirCounterCubit.storageKey)!);
    expect(saved['count'], 5);
    await cubit.close();
  });

  test('close menulis nilai terakhir tanpa menunggu debounce', () async {
    final store = await _store();
    final cubit = await _cubit(store);

    cubit.tap();
    cubit.tap();
    await cubit.close();

    final saved = jsonDecode(store.read<String>(ZikirCounterCubit.storageKey)!);
    expect(saved['count'], 2);
  });

  test(
    'flush saat app di-pause menulis segera tanpa menunggu debounce',
    () async {
      final store = await _store();
      final cubit = await _cubit(store);

      cubit.tap();
      expect(store.read<String>(ZikirCounterCubit.storageKey), isNull);

      cubit.flush();

      final saved = jsonDecode(
        store.read<String>(ZikirCounterCubit.storageKey)!,
      );
      expect(saved['count'], 1);
    },
  );

  test(
    'data tersimpan yang rusak atau di luar katalog dimulai dari nol',
    () async {
      final corrupt = await _cubit(
        await _store({ZikirCounterCubit.storageKey: 'bukan json'}),
      );
      expect(corrupt.state.count, 0);
      expect(corrupt.state.beadStep, 0);
      expect(corrupt.state.tasflow.isActive, isFalse);

      final outOfRange = await _cubit(
        await _store({
          ZikirCounterCubit.storageKey: jsonEncode({
            'readingIndex': 99,
            'targetIndex': -1,
            'count': -5,
            'beadStep': -2,
            'steps': [
              {'r': 99, 't': 0},
            ],
            'stepIndex': 4,
            'finished': true,
          }),
        }),
      );
      expect(outOfRange.state.readingIndex, 0);
      expect(outOfRange.state.targetIndex, 0);
      expect(outOfRange.state.count, 0);
      expect(outOfRange.state.beadStep, 0);
      expect(outOfRange.state.tasflow.isActive, isFalse);
    },
  );
}
