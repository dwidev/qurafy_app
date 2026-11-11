import 'package:equatable/equatable.dart';

/// Sumber audio yang bisa dimasukkan ke [ChapterAudioPlayerService].
///
/// Sengaja tidak memakai entity feature supaya layer `core` tidak bergantung
/// pada feature tertentu.
class PlayableAudioTrack extends Equatable {
  final String id;
  final String url;
  final String title;
  final String album;
  final Duration duration;

  const PlayableAudioTrack({
    required this.id,
    required this.url,
    required this.title,
    required this.album,
    required this.duration,
  });

  @override
  List<Object?> get props => [id, url, title, album, duration];
}
