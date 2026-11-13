# Panduan Implementasi Fitur Waktu Sholat On-Device (Flutter Mobile)

**Target:** Flutter Mobile App Repository (`qurafy-mobile`)  
**Metode:** On-Device Astronomical Calculation (100% Offline & 0 ms Latency)  
**Referensi Standar:** Kementerian Agama Republik Indonesia (Kemenag RI / SIHAT)

---

## 1. Konfigurasi Dependencies (`pubspec.yaml`)

Tambahkan package berikut ke file `pubspec.yaml` mobile:

```yaml
dependencies:
  flutter:
    sdk: flutter

  # 1. Formula waktu sholat astronomis
  adhan: ^2.0.0+1

  # 2. Lokasi GPS & Reverse Geocoding
  geolocator: ^13.0.0
  geocoding: ^3.0.0

  # 3. Format jam & tanggal
  intl: ^0.19.0
```

---

## 2. Konfigurasi Permission (Android & iOS)

### A. Android (`android/app/src/main/AndroidManifest.xml`)

Tambahkan izin akses lokasi di dalam tag `<manifest>`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Izin Akses Lokasi untuk Waktu Sholat -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />

    <application ...>
        ...
    </application>
</manifest>
```

### B. iOS (`ios/Runner/Info.plist`)

Tambahkan deskripsi perizinan di dalam tag `<dict>`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Qurafy memerlukan lokasi Anda untuk menghitung waktu sholat yang akurat sesuai daerah Anda.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Qurafy memerlukan lokasi Anda untuk menghitung waktu sholat yang akurat.</string>
```

---

## 3. Data Model (`lib/data/models/prayer_schedule_model.dart`)

```dart
enum PrayerType { subuh, terbit, dzuhur, ashar, maghrib, isya }

class PrayerScheduleModel {
  final String locationName; // "Jakarta, ID"
  final DateTime subuh;
  final DateTime terbit;
  final DateTime dzuhur;
  final DateTime ashar;
  final DateTime maghrib;
  final DateTime isya;
  final PrayerType nextPrayer;
  final String nextPrayerName; // "Dzuhur"
  final DateTime nextPrayerTime;
  final Duration timeRemainingToNext;

  PrayerScheduleModel({
    required this.locationName,
    required this.subuh,
    required this.terbit,
    required this.dzuhur,
    required this.ashar,
    required this.maghrib,
    required this.isya,
    required this.nextPrayer,
    required this.nextPrayerName,
    required this.nextPrayerTime,
    required this.timeRemainingToNext,
  });

  /// Format countdown timer: "45m" atau "1j 15m" atau "12:00"
  String get countdownFormatted {
    final hours = timeRemainingToNext.inHours;
    final minutes = timeRemainingToNext.inMinutes % 60;
    if (hours > 0) {
      return '${hours}j ${minutes}m';
    }
    return '${minutes}m';
  }
}
```

---

## 4. Service Perhitungan On-Device (`lib/core/services/prayer_time_service.dart`)

```dart
import 'package:adhan/adhan.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qurafy/data/models/prayer_schedule_model.dart';

class PrayerTimeService {
  // Koordinat Default Fallback (Jakarta) jika izin GPS ditolak
  static const double defaultLat = -6.2088;
  static const double defaultLng = 106.8456;
  static const String defaultCity = 'Jakarta, ID';

  /// Parameter Resmi Kemenag RI:
  /// - Subuh: 20.0°
  /// - Isya: 18.0°
  /// - Ihtiyat (Pengaman): +2 menit, kecuali Terbit -2 menit
  /// - Madhab: Shafi'i
  static CalculationParameters getKemenagParameters() {
    final params = CalculationMethod.singapore.getParameters();
    params.fajrAngle = 20.0;
    params.ishaAngle = 18.0;
    params.madhab = Madhab.shafi;

    // Safety margin ihtiyat Kemenag RI
    params.adjustments.fajr = 2;
    params.adjustments.sunrise = -2;
    params.adjustments.dhuhr = 2;
    params.adjustments.asr = 2;
    params.adjustments.maghrib = 2;
    params.adjustments.isha = 2;

    return params;
  }

  /// Menghitung jadwal sholat berdasarkan lokasi saat ini (atau fallback default)
  static Future<PrayerScheduleModel> calculateSchedule() async {
    double lat = defaultLat;
    double lng = defaultLng;
    String cityName = defaultCity;

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 4),
          ),
        );
        lat = position.latitude;
        lng = position.longitude;

        final placemarks = await placemarkFromCoordinates(lat, lng);
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final city = place.subAdministrativeArea ?? place.locality ?? 'Indonesia';
          final country = place.isoCountryCode ?? 'ID';
          cityName = '$city, $country';
        }
      }
    } catch (_) {
      // Gunakan fallback default jika GPS tidak aktif / timeout
    }

    final coordinates = Coordinates(lat, lng);
    final params = getKemenagParameters();
    final now = DateTime.now();
    final dateComponents = DateComponents.from(now);

    final prayerTimes = PrayerTimes(coordinates, dateComponents, params);

    // Tentukan waktu sholat berikutnya
    final next = prayerTimes.nextPrayer();
    PrayerType nextType = PrayerType.subuh;
    String nextName = 'Subuh';
    DateTime nextTime = prayerTimes.fajr;

    switch (next) {
      case Prayer.fajr:
        nextType = PrayerType.subuh;
        nextName = 'Subuh';
        nextTime = prayerTimes.fajr;
        break;
      case Prayer.sunrise:
        nextType = PrayerType.terbit;
        nextName = 'Terbit';
        nextTime = prayerTimes.sunrise;
        break;
      case Prayer.dhuhr:
        nextType = PrayerType.dzuhur;
        nextName = 'Dzuhur';
        nextTime = prayerTimes.dhuhr;
        break;
      case Prayer.asr:
        nextType = PrayerType.ashar;
        nextName = 'Ashar';
        nextTime = prayerTimes.asr;
        break;
      case Prayer.maghrib:
        nextType = PrayerType.maghrib;
        nextName = 'Maghrib';
        nextTime = prayerTimes.maghrib;
        break;
      case Prayer.isha:
        nextType = PrayerType.isya;
        nextName = 'Isya';
        nextTime = prayerTimes.isha;
        break;
      case Prayer.none:
        // Jika sudah melewati Isya, sholat berikutnya adalah Subuh besok
        final tomorrow = now.add(const Duration(days: 1));
        final tomorrowTimes = PrayerTimes(coordinates, DateComponents.from(tomorrow), params);
        nextType = PrayerType.subuh;
        nextName = 'Subuh';
        nextTime = tomorrowTimes.fajr;
        break;
    }

    Duration diff = nextTime.difference(now);
    if (diff.isNegative) diff = Duration.zero;

    return PrayerScheduleModel(
      locationName: cityName,
      subuh: prayerTimes.fajr,
      terbit: prayerTimes.sunrise,
      dzuhur: prayerTimes.dhuhr,
      ashar: prayerTimes.asr,
      maghrib: prayerTimes.maghrib,
      isya: prayerTimes.isha,
      nextPrayer: nextType,
      nextPrayerName: nextName,
      nextPrayerTime: nextTime,
      timeRemainingToNext: diff,
    );
  }
}
```

---

## 5. State Management & Real-Time Ticker (`lib/presentation/providers/prayer_time_notifier.dart`)

Gunakan StateNotifier / ChangeNotifier / BLoC dengan timer per detik/menit untuk memperbarui countdown secara halus:

```dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:qurafy/core/services/prayer_time_service.dart';
import 'package:qurafy/data/models/prayer_schedule_model.dart';

class PrayerTimeNotifier extends ChangeNotifier {
  PrayerScheduleModel? _schedule;
  Timer? _timer;
  bool _isLoading = true;

  PrayerScheduleModel? get schedule => _schedule;
  bool get isLoading => _isLoading;

  PrayerTimeNotifier() {
    init();
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    _schedule = await PrayerTimeService.calculateSchedule();
    _isLoading = false;
    notifyListeners();

    // Jalankan timer setiap 30 detik untuk memperbarui countdown sisa waktu
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) async {
      _schedule = await PrayerTimeService.calculateSchedule();
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
```
