import 'package:equatable/equatable.dart';

import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_schedule.dart';

abstract class AdhanEvent extends Equatable {
  const AdhanEvent();

  @override
  List<Object?> get props => [];
}

/// Memuat preferensi, menyelaraskan alarm, dan memasang timer adzan in-app.
class AdhanLoadRequested extends AdhanEvent {
  const AdhanLoadRequested();
}

/// Pengguna mengubah sakelar induk, mode, atau waktu aktif.
class AdhanSettingsChanged extends AdhanEvent {
  final AdhanSettings settings;

  const AdhanSettingsChanged(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// Waktu sholat tiba (dari timer, notifikasi yang ditekan, atau peluncuran
/// aplikasi dari keadaan mati).
class AdhanPlayRequested extends AdhanEvent {
  final PrayerType prayer;

  /// Dipakai tombol debug: putar walau mode/preferensi tidak mengizinkan.
  final bool ignoreSettings;

  const AdhanPlayRequested(this.prayer, {this.ignoreSettings = false});

  @override
  List<Object?> get props => [prayer];
}

class AdhanStopRequested extends AdhanEvent {
  const AdhanStopRequested();
}

class AdhanExactAlarmPermissionRequested extends AdhanEvent {
  const AdhanExactAlarmPermissionRequested();
}

class AdhanNoticeDismissed extends AdhanEvent {
  const AdhanNoticeDismissed();
}

/// Hanya dipakai build debug: menjadwalkan satu notifikasi 1 menit dari
/// sekarang untuk memeriksa bunyi dan tampilan notifikasi di perangkat.
class AdhanTestScheduled extends AdhanEvent {
  const AdhanTestScheduled();
}

/// Hanya dipakai build debug: langsung memutar adzan in-app tanpa menunggu
/// jadwal, untuk memeriksa audio penuh dan tombol "Hentikan adzan".
class AdhanTestPlayRequested extends AdhanEvent {
  const AdhanTestPlayRequested();
}
