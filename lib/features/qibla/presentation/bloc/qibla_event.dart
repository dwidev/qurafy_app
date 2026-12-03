import 'package:equatable/equatable.dart';

import 'qibla_state.dart';

abstract class QiblaEvent extends Equatable {
  const QiblaEvent();

  @override
  List<Object?> get props => [];
}

class QiblaStarted extends QiblaEvent {
  const QiblaStarted();
}

class QiblaHeadingReceived extends QiblaEvent {
  final double heading;

  const QiblaHeadingReceived(this.heading);

  @override
  List<Object?> get props => [heading];
}

class QiblaSensorFailed extends QiblaEvent {
  final String message;
  final QiblaErrorKind kind;

  const QiblaSensorFailed(this.message, {this.kind = QiblaErrorKind.custom});

  @override
  List<Object?> get props => [message, kind];
}
