import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:injectable/injectable.dart';

/// Resolve zona waktu IANA perangkat (`flutter_timezone`).
///
/// Tidak membutuhkan izin lokasi: `flutter_timezone` membaca offset perangkat.
/// Bila gagal, jatuh ke `Asia/Jakarta` (default server).
@injectable
class ResolveDeviceTimezoneUseCase {
  const ResolveDeviceTimezoneUseCase();

  Future<String> call() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      if (info.identifier.isNotEmpty) return info.identifier;
    } catch (_) {}
    return 'Asia/Jakarta';
  }
}
