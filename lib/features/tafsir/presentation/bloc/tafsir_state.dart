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

  const TafsirError(this.message);

  @override
  List<Object?> get props => [message];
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
