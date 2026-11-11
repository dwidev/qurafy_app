import '../entities/qibla_direction.dart';

abstract class QiblaRepository {
  /// Arah kiblat dari koordinat pengguna. Gagal bila lokasi tidak tersedia.
  Future<QiblaDirection> getQiblaDirection();

  /// Heading ponsel dari sensor kompas. Stream berakhir dengan error bila
  /// perangkat tidak punya sensor gerak.
  Stream<double> watchHeading();
}
