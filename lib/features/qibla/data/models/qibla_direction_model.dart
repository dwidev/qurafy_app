import '../../domain/entities/qibla_direction.dart';

class QiblaDirectionModel {
  const QiblaDirectionModel({
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.bearing,
  });

  final String locationName;
  final double latitude;
  final double longitude;
  final double bearing;

  QiblaDirection toDomain() => QiblaDirection(
    locationName: locationName,
    latitude: latitude,
    longitude: longitude,
    bearing: bearing,
  );
}
