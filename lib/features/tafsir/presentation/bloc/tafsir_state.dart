import 'package:equatable/equatable.dart';

import '../../domain/entities/tafsir.dart';

sealed class TafsirState extends Equatable {
  const TafsirState();

  @override
  List<Object?> get props => [];
}

class TafsirInitial extends TafsirState {
  const TafsirInitial();
}

class TafsirLoading extends TafsirState {
  const TafsirLoading();
}

class TafsirError extends TafsirState {
  final String message;
  final String? code;
  final bool isUnavailable;

  const TafsirError(this.message, {this.code, this.isUnavailable = false});

  @override
  List<Object?> get props => [message, code, isUnavailable];
}

class TafsirLoaded extends TafsirState {
  final List<Tafsir> sources;
  final int selectedIndex;

  const TafsirLoaded({required this.sources, this.selectedIndex = 0});

  Tafsir get selected => sources[selectedIndex];

  TafsirLoaded copyWith({int? selectedIndex}) {
    return TafsirLoaded(
      sources: sources,
      selectedIndex: selectedIndex ?? this.selectedIndex,
    );
  }

  @override
  List<Object?> get props => [sources, selectedIndex];
}
