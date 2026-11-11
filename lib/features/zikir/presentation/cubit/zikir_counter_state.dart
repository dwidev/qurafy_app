import 'package:equatable/equatable.dart';

import '../../domain/entities/tasflow.dart';
import '../../domain/entities/zikir_reading.dart';
import '../../domain/zikir_catalog.dart';

/// Seluruh keadaan layar Tasbih Digital.
///
/// Hitungan per langkah tetap satu angka ([count]): di mode bebas ia dihitung
/// terhadap target pilihan, di mode Tasflow terhadap target langkah aktif.
class ZikirCounterState extends Equatable {
  final int readingIndex;
  final int targetIndex;
  final int count;

  /// Jumlah ketukan sejak rangkaian dimulai. Dipakai butir tasbih supaya
  /// lengkungan terus maju walau hitungan per langkah Tasflow kembali ke nol.
  final int beadStep;
  final Tasflow tasflow;

  const ZikirCounterState({
    this.readingIndex = 0,
    this.targetIndex = 0,
    this.count = 0,
    this.beadStep = 0,
    this.tasflow = const Tasflow(),
  });

  bool get isFlowActive => tasflow.isActive;

  bool get isFlowFinished => tasflow.finished;

  ZikirReading get reading =>
      kZikirReadings[isFlowActive
          ? tasflow.currentStep.readingIndex
          : readingIndex];

  int get target => isFlowActive
      ? tasflow.currentStep.target
      : kZikirTargets[targetIndex].value;

  bool get isReached => isFlowFinished || (target > 0 && count >= target);

  ZikirCounterState copyWith({
    int? readingIndex,
    int? targetIndex,
    int? count,
    int? beadStep,
    Tasflow? tasflow,
  }) {
    return ZikirCounterState(
      readingIndex: readingIndex ?? this.readingIndex,
      targetIndex: targetIndex ?? this.targetIndex,
      count: count ?? this.count,
      beadStep: beadStep ?? this.beadStep,
      tasflow: tasflow ?? this.tasflow,
    );
  }

  @override
  List<Object?> get props => [
    readingIndex,
    targetIndex,
    count,
    beadStep,
    tasflow,
  ];
}
