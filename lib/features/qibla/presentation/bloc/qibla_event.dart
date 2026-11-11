import 'package:equatable/equatable.dart';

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

  const QiblaSensorFailed(this.message);

  @override
  List<Object?> get props => [message];
}
