import 'package:equatable/equatable.dart';

import 'prayer_schedule.dart';

/// Cara pemberitahuan waktu sholat berbunyi dan tampil.
enum PrayerSoundMode {
  adhan('adhan'),
  vibrateOnly('vibrate'),
  silent('silent');

  const PrayerSoundMode(this.wireValue);

  final String wireValue;

  static PrayerSoundMode fromWire(String? value) {
    return values.firstWhere(
      (mode) => mode.wireValue == value,
      orElse: () => PrayerSoundMode.adhan,
    );
  }
}

/// Preferensi suara waktu sholat yang tersimpan per perangkat.
///
/// [enabled] adalah sakelar induk: saat `false` (bawaan) tidak ada alarm yang
/// dijadwalkan sama sekali. Fitur tidak pernah aktif sendiri; pengguna
/// menyalakannya dari layar Suara adzan. [mode] hanya berlaku bila sakelar induk menyala.
/// [activePrayers] tidak pernah memuat [PrayerType.terbit] karena terbit bukan
/// waktu sholat.
class AdhanSettings extends Equatable {
  /// Lima waktu sholat wajib, urut tampil.
  static const Set<PrayerType> fivePrayers = {
    PrayerType.subuh,
    PrayerType.dzuhur,
    PrayerType.ashar,
    PrayerType.maghrib,
    PrayerType.isya,
  };

  final bool enabled;
  final PrayerSoundMode mode;
  final Set<PrayerType> activePrayers;
  final bool playFullAdhanInApp;

  const AdhanSettings({
    this.enabled = false,
    this.mode = PrayerSoundMode.adhan,
    this.activePrayers = fivePrayers,
    this.playFullAdhanInApp = true,
  });

  AdhanSettings copyWith({
    bool? enabled,
    PrayerSoundMode? mode,
    Set<PrayerType>? activePrayers,
    bool? playFullAdhanInApp,
  }) {
    return AdhanSettings(
      enabled: enabled ?? this.enabled,
      mode: mode ?? this.mode,
      activePrayers:
          activePrayers ?? Set<PrayerType>.unmodifiable(this.activePrayers),
      playFullAdhanInApp: playFullAdhanInApp ?? this.playFullAdhanInApp,
    );
  }

  /// Apakah adzan penuh boleh diputar di dalam aplikasi untuk [prayer].
  bool playsSoundInApp(PrayerType prayer) {
    return enabled &&
        playFullAdhanInApp &&
        mode == PrayerSoundMode.adhan &&
        activePrayers.contains(prayer);
  }

  @override
  List<Object?> get props => [enabled, mode, activePrayers, playFullAdhanInApp];
}
