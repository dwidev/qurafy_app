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

  /// Kode kegagalan aksi tulis, dipakai UI untuk memilih pesan terlokalisasi.
  final String? errorCode;

  const HabitTrackerLoaded(this.data, {this.errorMessage, this.errorCode});

  @override
  List<Object?> get props => [data, errorMessage, errorCode];
}

class HabitTrackerFailure extends HabitTrackerState {
  final String message;
  final String? code;

  const HabitTrackerFailure(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}
