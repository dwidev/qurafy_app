import 'package:equatable/equatable.dart';

import '../../domain/entities/habit_day.dart';

abstract class HabitTrackerState extends Equatable {
  const HabitTrackerState();

  @override
  List<Object?> get props => [];
}

class HabitTrackerInitial extends HabitTrackerState {
  const HabitTrackerInitial();
}

class HabitTrackerLoading extends HabitTrackerState {
  const HabitTrackerLoading();
}

class HabitTrackerLoaded extends HabitTrackerState {
  final HabitDay data;

  /// Pesan gagal untuk aksi tulis (mis. simpan habit). Ditampilkan sebagai
  /// toast; data tetap utuh sehingga layar tidak berubah jadi halaman error.
  final String? errorMessage;

  const HabitTrackerLoaded(this.data, {this.errorMessage});

  @override
  List<Object?> get props => [data, errorMessage];
}

class HabitTrackerFailure extends HabitTrackerState {
  final String message;

  const HabitTrackerFailure(this.message);

  @override
  List<Object?> get props => [message];
}
