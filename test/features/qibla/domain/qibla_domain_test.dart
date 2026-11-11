import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/qibla/domain/entities/qibla_direction.dart';
import 'package:qurafy_app/features/qibla/domain/services/heading_filter.dart';

void main() {
  group('HeadingFilter', () {
    test('first sample passes through unchanged', () {
      expect(HeadingFilter().add(120.0), 120.0);
    });

    test('smooths across the 360/0 seam without spinning backwards', () {
      final filter = HeadingFilter(factor: 0.5);
      filter.add(359.0);

      expect(filter.add(1.0), closeTo(0.0, 0.001));
    });
  });

  group('QiblaDirection.isAligned', () {
    const direction = QiblaDirection(
      locationName: 'Jakarta, ID',
      latitude: -6.2088,
      longitude: 106.8456,
      bearing: 295.15,
    );

    test('matches within tolerance', () {
      expect(direction.isAligned(295.15), isTrue);
      expect(direction.isAligned(298.0), isTrue);
    });

    test('rejects outside tolerance', () {
      expect(direction.isAligned(305.0), isFalse);
    });

    test('wraps across north', () {
      const north = QiblaDirection(
        locationName: 'Test',
        latitude: 0.0,
        longitude: 0.0,
        bearing: 359.0,
      );

      expect(north.isAligned(1.0), isTrue);
    });
  });

  group('QiblaDirection.turnFrom', () {
    const direction = QiblaDirection(
      locationName: 'Jakarta, ID',
      latitude: -6.2088,
      longitude: 106.8456,
      bearing: 295.15,
    );

    test('positive means kiblat is to the right', () {
      expect(direction.turnFrom(280.0), closeTo(15.15, 0.001));
    });

    test('negative means kiblat is to the left', () {
      expect(direction.turnFrom(310.0), closeTo(-14.85, 0.001));
    });

    test('takes the short way across north', () {
      expect(direction.turnFrom(300.0), closeTo(-4.85, 0.001));
    });
  });
}
