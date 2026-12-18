import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/storage/qurafy_preference_store.dart';
import '../../domain/entities/tasflow.dart';
import '../../domain/zikir_catalog.dart';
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
///
/// Hitungan disimpan ke [QurafyPreferenceStore] agar tidak hilang saat app
/// ditutup. Penulisan ditunda [writeDelay] supaya rentetan ketukan cepat hanya
/// menghasilkan satu penulisan; state terakhir tetap ditulis saat cubit ditutup.
@injectable
class ZikirCounterCubit extends Cubit<ZikirCounterState> {
  static const String storageKey = StorageKeys.zikirSession;
  static const Duration writeDelay = Duration(milliseconds: 400);

  final QurafyPreferenceStore _store;
  Timer? _writeTimer;
  bool _dirty = false;

  ZikirCounterCubit(this._store) : super(_restore(_store));

  @override
  void emit(ZikirCounterState state) {
    super.emit(state);
    _dirty = true;
    _writeTimer?.cancel();
    _writeTimer = Timer(writeDelay, _flush);
  }

  /// Tulis state terakhir sekarang juga, membatalkan penundaan yang tersisa.
  ///
  /// Publik supaya halaman bisa memanggilnya saat app masuk background:
  /// proses yang di-swipe dari recents tidak selalu menutup cubit.
  void flush() => _flush();

  void _flush() {
    _writeTimer?.cancel();
    _writeTimer = null;
    if (!_dirty) return;
    _dirty = false;
    unawaited(_store.write<String>(storageKey, _encode(state)));
  }

  @override
  Future<void> close() {
    _flush();
    return super.close();
  }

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

  static String _encode(ZikirCounterState state) {
    return jsonEncode({
      'readingIndex': state.readingIndex,
      'targetIndex': state.targetIndex,
      'count': state.count,
      'beadStep': state.beadStep,
      'steps': [
        for (final step in state.tasflow.steps)
          {'r': step.readingIndex, 't': step.target},
      ],
      'stepIndex': state.tasflow.stepIndex,
      'finished': state.tasflow.finished,
    });
  }

  /// Nilai tersimpan yang rusak atau di luar katalog diabaikan, bukan membuat
  /// halaman gagal dibuka.
  static ZikirCounterState _restore(QurafyPreferenceStore store) {
    final raw = store.read<String>(storageKey);
    if (raw == null) return const ZikirCounterState();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const ZikirCounterState();

      final flow = _restoreFlow(decoded);
      var count = _validCount(decoded['count']);

      // Hitungan yang sudah mencapai target langkah aktif berarti langkah itu
      // seharusnya sudah lewat; data seperti ini dimulai ulang dari nol.
      if (flow.isActive && !flow.finished && count >= flow.currentStep.target) {
        count = 0;
      }

      return ZikirCounterState(
        readingIndex: _validIndex(
          decoded['readingIndex'],
          kZikirReadings.length,
        ),
        targetIndex: _validIndex(decoded['targetIndex'], kZikirTargets.length),
        count: count,
        beadStep: _validCount(decoded['beadStep']),
        tasflow: flow,
      );
    } on FormatException {
      return const ZikirCounterState();
    }
  }

  static int _validIndex(Object? value, int length) {
    return value is int && value >= 0 && value < length ? value : 0;
  }

  static int _validCount(Object? value) {
    return value is int && value >= 0 ? value : 0;
  }

  static Tasflow _restoreFlow(Map<String, dynamic> json) {
    final rawSteps = json['steps'];
    if (rawSteps is! List || rawSteps.isEmpty) return const Tasflow();

    final steps = <TasflowStep>[];
    for (final raw in rawSteps) {
      if (raw is! Map) return const Tasflow();
      final readingIndex = raw['r'];
      final target = raw['t'];
      if (readingIndex is! int ||
          readingIndex < 0 ||
          readingIndex >= kZikirReadings.length ||
          target is! int ||
          target <= 0) {
        return const Tasflow();
      }
      steps.add(TasflowStep(readingIndex: readingIndex, target: target));
    }

    final stepIndex = json['stepIndex'];
    final finished = json['finished'];
    if (stepIndex is! int ||
        stepIndex < 0 ||
        stepIndex >= steps.length ||
        finished is! bool) {
      return const Tasflow();
    }

    return Tasflow(steps: steps, stepIndex: stepIndex, finished: finished);
  }
}
