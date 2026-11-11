import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/reciter.dart';
import '../../../quran/domain/entities/surah.dart';

/// Satu track di pemutar murottal: satu surah penuh yang dibacakan satu qari.
///
/// Model ini sengaja memisahkan [duration] dari [surah] karena durasi audio
/// berasal dari backend (endpoint chapter audio), bukan dari jumlah ayat.
class PlayerTrack extends Equatable {
  final Surah surah;
  final Reciter reciter;
  final Duration duration;

  const PlayerTrack({
    required this.surah,
    required this.reciter,
    required this.duration,
  });

  PlayerTrack copyWith({Reciter? reciter, Duration? duration}) {
    return PlayerTrack(
      surah: surah,
      reciter: reciter ?? this.reciter,
      duration: duration ?? this.duration,
    );
  }

  @override
  List<Object?> get props => [surah, reciter, duration];
}
