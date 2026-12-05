/// Menyelaraskan `tz.local` dengan zona perangkat saat app kembali ke depan.
///
/// `tz.local` hanya dipasang sekali saat startup, jadi alarm yang dihitung
/// sesudahnya memakai zona lama bila perangkat berpindah zona (perjalanan /
/// DST). Reschedule hanya dilakukan bila zona platform benar-benar berubah.
class TimezoneChangeHandler {
  final Future<String> Function() readPlatformZone;
  final String Function() installedZone;
  final Future<void> Function(String zone) onZoneChanged;

  const TimezoneChangeHandler({
    required this.readPlatformZone,
    required this.installedZone,
    required this.onZoneChanged,
  });

  Future<void> syncOnResume() async {
    String platformZone;
    try {
      platformZone = await readPlatformZone();
    } catch (_) {
      return;
    }
    if (platformZone.isEmpty || platformZone == installedZone()) return;

    try {
      await onZoneChanged(platformZone);
    } catch (_) {
      // Kegagalan reschedule tidak boleh menjatuhkan app saat resume.
    }
  }
}
