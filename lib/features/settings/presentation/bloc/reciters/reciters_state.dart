import 'package:equatable/equatable.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';

abstract class RecitersState extends Equatable {
  const RecitersState();

  @override
  List<Object?> get props => [];
}

class RecitersInitial extends RecitersState {
  const RecitersInitial();
}

class RecitersLoading extends RecitersState {
  const RecitersLoading();
}

class RecitersLoaded extends RecitersState {
  final List<Reciter> reciters;

  const RecitersLoaded(this.reciters);

  @override
  List<Object?> get props => [reciters];
}

class RecitersError extends RecitersState {
  final String message;
  final String? code;

  const RecitersError(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}
