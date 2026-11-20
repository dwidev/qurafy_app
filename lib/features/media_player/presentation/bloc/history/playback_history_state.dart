import 'package:equatable/equatable.dart';

import '../../../domain/entities/playback_history_entry.dart';

/// Daftar riwayat putar di perangkat ini, terbaru lebih dulu.
class PlaybackHistoryState extends Equatable {
  final List<PlaybackHistoryEntry> entries;

  const PlaybackHistoryState({this.entries = const []});

  PlaybackHistoryState copyWith({List<PlaybackHistoryEntry>? entries}) {
    return PlaybackHistoryState(entries: entries ?? this.entries);
  }

  @override
  List<Object?> get props => [entries];
}
