import 'package:equatable/equatable.dart';

enum PrayerType { subuh, terbit, dzuhur, ashar, maghrib, isya }

class PrayerSchedule extends Equatable {
  final String locationName;
  final DateTime subuh;
  final DateTime terbit;
  final DateTime dzuhur;
  final DateTime ashar;
  final DateTime maghrib;
  final DateTime isya;
  final PrayerType nextPrayer;
  final String nextPrayerName;
  final DateTime nextPrayerTime;
  final Duration timeRemainingToNext;

  const PrayerSchedule({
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

  String get countdownFormatted => formatDuration(timeRemainingToNext);

  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours > 0) {
      return '${hours}j ${minutes}m';
    }
    return '${minutes}m';
  }

  /// Dzuhur tampil sebagai "Jumat" bagi pengguna laki-laki pada hari Jumat.
  static bool isJumuah(PrayerType type, DateTime date, String? gender) =>
      type == PrayerType.dzuhur &&
      gender == 'male' &&
      date.weekday == DateTime.friday;

  static String getPrayerName(PrayerType type) {
    switch (type) {
      case PrayerType.subuh:
        return 'Subuh';
      case PrayerType.terbit:
        return 'Terbit';
      case PrayerType.dzuhur:
        return 'Dzuhur';
      case PrayerType.ashar:
        return 'Ashar';
      case PrayerType.maghrib:
        return 'Maghrib';
      case PrayerType.isya:
        return 'Isya';
    }
  }

  DateTime getTimeFor(PrayerType type) {
    switch (type) {
      case PrayerType.subuh:
        return subuh;
      case PrayerType.terbit:
        return terbit;
      case PrayerType.dzuhur:
        return dzuhur;
      case PrayerType.ashar:
        return ashar;
      case PrayerType.maghrib:
        return maghrib;
      case PrayerType.isya:
        return isya;
    }
  }

  String getFormattedTime(PrayerType type) {
    final dt = getTimeFor(type);
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Duration timeRemainingUntil(PrayerType type, [DateTime? from]) {
    final now = from ?? DateTime.now();
    var target = getTimeFor(type);
    if (target.isBefore(now)) {
      target = target.add(const Duration(days: 1));
    }
    return target.difference(now);
  }

  String getRemainingFormattedUntil(PrayerType type, [DateTime? from]) {
    final diff = timeRemainingUntil(type, from);
    return formatDuration(diff);
  }

  PrayerType getActivePrayerPeriod([DateTime? from]) {
    final now = from ?? DateTime.now();

    final PrayerType next;
    final PrayerType prev;
    final Duration diff;

    if (now.isBefore(subuh)) {
      next = PrayerType.subuh;
      prev = PrayerType.isya;
      diff = subuh.difference(now);
    } else if (now.isBefore(dzuhur)) {
      next = PrayerType.dzuhur;
      prev = PrayerType.subuh;
      diff = dzuhur.difference(now);
    } else if (now.isBefore(ashar)) {
      next = PrayerType.ashar;
      prev = PrayerType.dzuhur;
      diff = ashar.difference(now);
    } else if (now.isBefore(maghrib)) {
      next = PrayerType.maghrib;
      prev = PrayerType.ashar;
      diff = maghrib.difference(now);
    } else if (now.isBefore(isya)) {
      next = PrayerType.isya;
      prev = PrayerType.maghrib;
      diff = isya.difference(now);
    } else {
      next = PrayerType.subuh;
      prev = PrayerType.isya;
      final tomorrowSubuh = subuh.add(const Duration(days: 1));
      diff = tomorrowSubuh.difference(now);
    }

    if (diff.inMinutes <= 60) {
      return next;
    } else {
      return prev;
    }
  }

  PrayerSchedule recalculateRemaining([DateTime? from]) {
    final now = from ?? DateTime.now();

    PrayerType nextType = PrayerType.subuh;
    String nextName = 'Subuh';
    DateTime nextTime = subuh;

    if (now.isBefore(subuh)) {
      nextType = PrayerType.subuh;
      nextName = 'Subuh';
      nextTime = subuh;
    } else if (now.isBefore(terbit)) {
      nextType = PrayerType.terbit;
      nextName = 'Terbit';
      nextTime = terbit;
    } else if (now.isBefore(dzuhur)) {
      nextType = PrayerType.dzuhur;
      nextName = 'Dzuhur';
      nextTime = dzuhur;
    } else if (now.isBefore(ashar)) {
      nextType = PrayerType.ashar;
      nextName = 'Ashar';
      nextTime = ashar;
    } else if (now.isBefore(maghrib)) {
      nextType = PrayerType.maghrib;
      nextName = 'Maghrib';
      nextTime = maghrib;
    } else if (now.isBefore(isya)) {
      nextType = PrayerType.isya;
      nextName = 'Isya';
      nextTime = isya;
    } else {
      nextType = PrayerType.subuh;
      nextName = 'Subuh';
      nextTime = subuh.add(const Duration(days: 1));
    }

    var diff = nextTime.difference(now);
    if (diff.isNegative) diff = Duration.zero;

    return copyWith(
      nextPrayer: nextType,
      nextPrayerName: nextName,
      nextPrayerTime: nextTime,
      timeRemainingToNext: diff,
    );
  }

  PrayerSchedule copyWith({
    String? locationName,
    DateTime? subuh,
    DateTime? terbit,
    DateTime? dzuhur,
    DateTime? ashar,
    DateTime? maghrib,
    DateTime? isya,
    PrayerType? nextPrayer,
    String? nextPrayerName,
    DateTime? nextPrayerTime,
    Duration? timeRemainingToNext,
  }) {
    return PrayerSchedule(
      locationName: locationName ?? this.locationName,
      subuh: subuh ?? this.subuh,
      terbit: terbit ?? this.terbit,
      dzuhur: dzuhur ?? this.dzuhur,
      ashar: ashar ?? this.ashar,
      maghrib: maghrib ?? this.maghrib,
      isya: isya ?? this.isya,
      nextPrayer: nextPrayer ?? this.nextPrayer,
      nextPrayerName: nextPrayerName ?? this.nextPrayerName,
      nextPrayerTime: nextPrayerTime ?? this.nextPrayerTime,
      timeRemainingToNext: timeRemainingToNext ?? this.timeRemainingToNext,
    );
  }

  @override
  List<Object?> get props => [
    locationName,
    subuh,
    terbit,
    dzuhur,
    ashar,
    maghrib,
    isya,
    nextPrayer,
    nextPrayerName,
    nextPrayerTime,
    timeRemainingToNext,
  ];
}
