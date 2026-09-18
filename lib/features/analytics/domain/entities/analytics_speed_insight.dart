import 'package:equatable/equatable.dart';

class TimeDistribution extends Equatable {
  final int subuh;
  final int dhuha;
  final int dzuhur;
  final int ashar;
  final int maghrib;
  final int isya;
  final int night;

  const TimeDistribution({
    required this.subuh,
    required this.dhuha,
    required this.dzuhur,
    required this.ashar,
    required this.maghrib,
    required this.isya,
    required this.night,
  });

  @override
  List<Object?> get props => [
    subuh,
    dhuha,
    dzuhur,
    ashar,
    maghrib,
    isya,
    night,
  ];
}

class AnalyticsSpeedInsight extends Equatable {
  final double averageMinutesPerPage;
  final String primeTimeWindow;
  final TimeDistribution timeDistribution;

  const AnalyticsSpeedInsight({
    required this.averageMinutesPerPage,
    required this.primeTimeWindow,
    required this.timeDistribution,
  });

  @override
  List<Object?> get props => [
    averageMinutesPerPage,
    primeTimeWindow,
    timeDistribution,
  ];
}
