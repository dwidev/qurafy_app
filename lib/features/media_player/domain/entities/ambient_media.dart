import 'ambient_sound.dart';

/// Sumber audio dan video untuk tiap suara latar.
///
/// Audio: Freesound, lisensi Creative Commons 0 (boleh dipakai komersial tanpa
/// atribusi). Klip dipilih yang panjang/loopable:
/// - Hujan  — https://freesound.org/s/525046/
/// - Angin  — https://freesound.org/s/530908/
/// - Ombak  — https://freesound.org/s/578524/
/// - Api    — https://freesound.org/s/729396/
/// - Hutan  — https://freesound.org/s/634511/
/// - Malam  — https://freesound.org/s/825635/
///
/// Video: Mixkit Free License 360p supaya ringan untuk latar, kecuali hujan
/// yang memakai klip Pexels (juga gratis) karena rintiknya lebih terasa.
class AmbientMedia {
  final String? audioUrl;
  final String? videoUrl;

  const AmbientMedia({this.audioUrl, this.videoUrl});
}

const Map<AmbientSound, AmbientMedia> ambientMediaCatalog = {
  AmbientSound.none: AmbientMedia(),
  AmbientSound.rain: AmbientMedia(
    audioUrl: 'https://cdn.freesound.org/previews/525/525046_10637780-lq.mp3',
    videoUrl:
        'https://videos.pexels.com/video-files/11347220/'
        '11347220-sd_640_360_24fps.mp4',
  ),
  AmbientSound.wind: AmbientMedia(
    audioUrl: 'https://cdn.freesound.org/previews/530/530908_9250976-lq.mp3',
    videoUrl: 'https://assets.mixkit.co/videos/1188/1188-360.mp4',
  ),
  AmbientSound.ocean: AmbientMedia(
    audioUrl: 'https://cdn.freesound.org/previews/578/578524_5487341-lq.mp3',
    videoUrl: 'https://assets.mixkit.co/videos/1954/1954-360.mp4',
  ),
  AmbientSound.fire: AmbientMedia(
    audioUrl: 'https://cdn.freesound.org/previews/729/729396_12863902-lq.mp3',
    videoUrl: 'https://assets.mixkit.co/videos/45676/45676-360.mp4',
  ),
  AmbientSound.forest: AmbientMedia(
    audioUrl: 'https://cdn.freesound.org/previews/634/634511_9662992-lq.mp3',
    videoUrl: 'https://assets.mixkit.co/videos/50847/50847-360.mp4',
  ),
  AmbientSound.night: AmbientMedia(
    audioUrl: 'https://cdn.freesound.org/previews/825/825635_11606594-lq.mp3',
    videoUrl: 'https://assets.mixkit.co/videos/4433/4433-360.mp4',
  ),
};
