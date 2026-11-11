import 'dart:math' as math;

import 'package:equatable/equatable.dart';

class QiblaDirection extends Equatable {
  /// Selisih sudut yang masih dianggap "tepat menghadap kiblat".
  static const double alignmentTolerance = 4.0;

  final String locationName;
  final double latitude;
  final double longitude;

  /// Sudut dari utara sejati menuju Ka'bah, searah jarum jam.
  final double bearing;

  const QiblaDirection({
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.bearing,
  });

  /// Selisih sudut terpendek dari arah hadap ponsel ke bearing kiblat, dalam
  /// rentang -180..180 derajat. Positif berarti kiblat ada di kanan.
  double turnFrom(double heading) {
    final diff = (bearing - heading) % 360.0;
    return diff > 180.0 ? diff - 360.0 : diff;
  }

  bool isAligned(double heading) {
    final diff = (heading - bearing).abs() % 360.0;
    return math.min(diff, 360.0 - diff) <= alignmentTolerance;
  }

  @override
  List<Object?> get props => [locationName, latitude, longitude, bearing];
}
