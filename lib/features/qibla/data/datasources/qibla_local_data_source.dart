import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:injectable/injectable.dart';

import '../../../../core/services/location_service.dart';
import '../models/qibla_direction_model.dart';

abstract class QiblaLocalDataSource {
  Future<QiblaDirectionModel> calculateDirection();
}

@LazySingleton(as: QiblaLocalDataSource)
class QiblaLocalDataSourceImpl implements QiblaLocalDataSource {
  final LocationService _locationService;

  const QiblaLocalDataSourceImpl(this._locationService);

  @override
  Future<QiblaDirectionModel> calculateDirection() async {
    final location = await _locationService.resolve();
    if (location == null) {
      throw PlatformException(
        code: 'LOCATION_UNAVAILABLE',
        message:
            'Location is unavailable. Turn on GPS and allow location access '
            'to calculate the Qibla direction.',
      );
    }

    final coordinates = Coordinates(location.latitude, location.longitude);
    return QiblaDirectionModel(
      locationName: location.name,
      latitude: location.latitude,
      longitude: location.longitude,
      bearing: Qibla(coordinates).direction,
    );
  }
}
