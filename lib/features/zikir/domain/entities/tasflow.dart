import 'package:equatable/equatable.dart';

/// Satu langkah Tasflow: indeks bacaan yang dipakai (mengacu ke daftar bacaan
/// di layar) dan jumlah hitungan sebelum bacaan otomatis berganti.
class TasflowStep extends Equatable {
  final int readingIndex;
  final int target;

  const TasflowStep({required this.readingIndex, required this.target});

  @override
  List<Object?> get props => [readingIndex, target];
}

/// Rangkaian zikir berurutan beserta posisi langkah yang sedang dijalani.
///
/// Immutable: setiap perpindahan mengembalikan `Tasflow` baru, jadi layar tidak
/// perlu menyimpan indeks langkah dan status selesai secara terpisah.
class Tasflow extends Equatable {
  final List<TasflowStep> steps;
  final int stepIndex;
  final bool finished;

  const Tasflow({
    this.steps = const [],
    this.stepIndex = 0,
    this.finished = false,
  });

  bool get isActive => steps.isNotEmpty;

  TasflowStep get currentStep => steps[stepIndex];

  /// Selesai satu ketukan langkah: pindah ke langkah berikutnya, atau tandai
  /// rangkaian tuntas bila langkah terakhir yang baru saja selesai.
  Tasflow advance() {
    if (!isActive || finished) return this;
    if (stepIndex < steps.length - 1) {
      return Tasflow(steps: steps, stepIndex: stepIndex + 1);
    }

    return Tasflow(steps: steps, stepIndex: stepIndex, finished: true);
  }

  /// Kembali ke langkah pertama tanpa mengubah rangkaiannya.
  Tasflow restart() => Tasflow(steps: steps);

  @override
  List<Object?> get props => [steps, stepIndex, finished];
}
