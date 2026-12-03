import 'package:equatable/equatable.dart';

import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_schedule.dart';

/// Jenis catatan sekali tampil yang dilokalkan di UI.
enum AdhanNoticeType { audioMissingOnLoad, audioMissingOnPlay, testScheduled }

/// Keadaan preferensi dan pemutaran adzan.
///
/// [notice] dan [noticeType] adalah pesan sekali tampil (mis. berkas suara
/// belum ada, izin ditolak). [needsExactAlarm] hanya berarti di Android;
/// platform lain selalu `false` karena alarmnya tidak dibatasi Doze.
class AdhanState extends Equatable {
  final bool isLoading;
  final AdhanSettings settings;
  final PrayerType? playingPrayer;
  final String? notice;
  final AdhanNoticeType? noticeType;
  final bool audioAvailable;

  /// Android membatasi alarm tepat waktu tanpa izin; true berarti izinnya
  /// belum ada sehingga jadwal bisa tertunda.
  final bool needsExactAlarm;

  const AdhanState({
    this.isLoading = true,
    this.settings = const AdhanSettings(),
    this.playingPrayer,
    this.notice,
    this.noticeType,
    this.audioAvailable = false,
    this.needsExactAlarm = false,
  });

  bool get hasNotice => noticeType != null || notice != null;

  AdhanState copyWith({
    bool? isLoading,
    AdhanSettings? settings,
    PrayerType? playingPrayer,
    bool clearPlaying = false,
    String? notice,
    AdhanNoticeType? noticeType,
    bool clearNotice = false,
    bool? audioAvailable,
    bool? needsExactAlarm,
  }) {
    return AdhanState(
      isLoading: isLoading ?? this.isLoading,
      settings: settings ?? this.settings,
      playingPrayer: clearPlaying
          ? null
          : (playingPrayer ?? this.playingPrayer),
      notice: clearNotice ? null : (notice ?? this.notice),
      noticeType: clearNotice ? null : (noticeType ?? this.noticeType),
      audioAvailable: audioAvailable ?? this.audioAvailable,
      needsExactAlarm: needsExactAlarm ?? this.needsExactAlarm,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    settings,
    playingPrayer,
    notice,
    noticeType,
    audioAvailable,
    needsExactAlarm,
  ];
}
