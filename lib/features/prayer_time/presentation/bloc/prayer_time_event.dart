import 'package:equatable/equatable.dart';

import '../../domain/entities/prayer_schedule.dart';

abstract class PrayerTimeEvent extends Equatable {
  const PrayerTimeEvent();

  @override
  List<Object?> get props => [];
}

class LoadPrayerTimeEvent extends PrayerTimeEvent {
  final bool forceRefresh;

  const LoadPrayerTimeEvent({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class PrayerTimeTickEvent extends PrayerTimeEvent {
  final DateTime? currentTime;

  const PrayerTimeTickEvent({this.currentTime});

  @override
  List<Object?> get props => [currentTime];
}

class SelectPreviewPrayerEvent extends PrayerTimeEvent {
  final PrayerType? prayerType;

  const SelectPreviewPrayerEvent(this.prayerType);

  @override
  List<Object?> get props => [prayerType];
}
