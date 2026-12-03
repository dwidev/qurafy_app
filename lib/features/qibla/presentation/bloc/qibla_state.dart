import 'package:equatable/equatable.dart';

import '../../domain/entities/qibla_direction.dart';

abstract class QiblaState extends Equatable {
  const QiblaState();

  @override
  List<Object?> get props => [];
}

class QiblaInitial extends QiblaState {
  const QiblaInitial();
}

class QiblaLoading extends QiblaState {
  const QiblaLoading();
}

class QiblaLoaded extends QiblaState {
  final QiblaDirection direction;

  /// `null` selama sampel kompas pertama belum masuk.
  final double? heading;

  const QiblaLoaded({required this.direction, this.heading});

  bool get isAligned =>
      heading != null && direction.isAligned(heading as double);

  QiblaLoaded copyWith({double? heading}) {
    return QiblaLoaded(direction: direction, heading: heading ?? this.heading);
  }

  @override
  List<Object?> get props => [direction, heading];
}

/// Jenis kegagalan sensor agar pesan galat bawaan bisa dilokalkan di UI.
enum QiblaErrorKind {
  custom,
  sensorTimeout,
  sensorUnavailable,
  locationUnavailable,
}

class QiblaError extends QiblaState {
  final String message;
  final QiblaErrorKind kind;

  const QiblaError(this.message, {this.kind = QiblaErrorKind.custom});

  @override
  List<Object?> get props => [message, kind];
}
