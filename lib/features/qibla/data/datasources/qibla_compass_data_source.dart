import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_device_compass/flutter_device_compass.dart';
import 'package:injectable/injectable.dart';

abstract class QiblaCompassDataSource {
  Stream<double> watchHeading();
}

/// Heading dari sensor fusion bawaan OS: `TYPE_ROTATION_VECTOR` di Android dan
/// `CLHeading` di iOS. Beda dari magnetometer mentah, hasilnya sudah
/// dikalibrasi sistem (bias magnet ponsel ikut dikompensasi) dan mengikuti
/// rotasi layar.
@LazySingleton(as: QiblaCompassDataSource)
class QiblaCompassDataSourceImpl implements QiblaCompassDataSource {
  const QiblaCompassDataSourceImpl();

  @override
  Stream<double> watchHeading() async* {
    final hasSensors = await FlutterCompass.hasSensors;
    final events = FlutterCompass.events;
    if (hasSensors == false || events == null) {
      throw PlatformException(
        code: 'COMPASS_UNAVAILABLE',
        message: 'Perangkat ini tidak punya sensor kompas.',
      );
    }

    yield* events
        .where((event) => event.heading != null)
        .map((event) => event.heading!);
  }
}
