import 'package:equatable/equatable.dart';

import '../../domain/entities/prayer_schedule.dart';

abstract class PrayerTimeState extends Equatable {
  const PrayerTimeState();

  @override
  List<Object?> get props => [];
}

class PrayerTimeInitial extends PrayerTimeState {
  const PrayerTimeInitial();
}

class PrayerTimeLoading extends PrayerTimeState {
  const PrayerTimeLoading();
}

class PrayerTimeLoaded extends PrayerTimeState {
  final PrayerSchedule schedule;
  final PrayerType? previewPrayer;
  final DateTime lastUpdated;

  const PrayerTimeLoaded({
    required this.schedule,
    this.previewPrayer,
    required this.lastUpdated,
  });

  PrayerType get activePrayer =>
      previewPrayer ?? schedule.getActivePrayerPeriod(lastUpdated);

  String? get previewInfo {
    if (previewPrayer != null) {
      final name = PrayerSchedule.getPrayerName(previewPrayer!);
      final remaining = schedule.getRemainingFormattedUntil(
        previewPrayer!,
        lastUpdated,
      );
      return '$remaining lagi menuju $name';
    }
    return '${schedule.countdownFormatted} lagi menuju ${schedule.nextPrayerName}';
  }

  PrayerTimeLoaded copyWith({
    PrayerSchedule? schedule,
    PrayerType? Function()? previewPrayer,
    DateTime? lastUpdated,
  }) {
    return PrayerTimeLoaded(
      schedule: schedule ?? this.schedule,
      previewPrayer: previewPrayer != null
          ? previewPrayer()
          : this.previewPrayer,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  @override
  List<Object?> get props => [schedule, previewPrayer, lastUpdated];
}

class PrayerTimeError extends PrayerTimeState {
  final String message;

  const PrayerTimeError(this.message);

  @override
  List<Object?> get props => [message];
}
