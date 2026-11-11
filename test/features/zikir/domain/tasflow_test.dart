import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/zikir/domain/entities/tasflow.dart';

void main() {
  const steps = [
    TasflowStep(readingIndex: 0, target: 33),
    TasflowStep(readingIndex: 1, target: 33),
  ];

  test('advance pindah ke langkah berikutnya tanpa mengubah rangkaian', () {
    const flow = Tasflow(steps: steps);
    final next = flow.advance();

    expect(next.stepIndex, 1);
    expect(next.steps, steps);
    expect(next.finished, isFalse);
  });

  test('advance di langkah terakhir menandai rangkaian selesai', () {
    const flow = Tasflow(steps: steps, stepIndex: 1);
    final done = flow.advance();

    expect(done.finished, isTrue);
    expect(done.stepIndex, 1);
  });

  test('rangkaian selesai diam, restart kembali ke langkah pertama', () {
    const done = Tasflow(steps: steps, stepIndex: 1, finished: true);
    expect(done.advance().finished, isTrue);

    final restarted = done.restart();
    expect(restarted.stepIndex, 0);
    expect(restarted.finished, isFalse);
  });

  test('tasflow kosong tidak aktif dan advance tidak mengubah apa pun', () {
    const empty = Tasflow();

    expect(empty.isActive, isFalse);
    expect(empty.advance().isActive, isFalse);
  });
}
