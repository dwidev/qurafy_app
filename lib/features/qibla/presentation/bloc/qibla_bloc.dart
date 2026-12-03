import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/services/heading_filter.dart';
import '../../domain/usecases/get_qibla_direction_use_case.dart';
import '../../domain/usecases/watch_compass_heading_use_case.dart';
import 'qibla_event.dart';
import 'qibla_state.dart';

@injectable
class QiblaBloc extends Bloc<QiblaEvent, QiblaState> {
  /// Sensor yang sehat mengirim sampel pertama jauh di bawah batas ini; kalau
  /// lewat, perangkat dianggap tidak punya kompas.
  static const Duration _firstSampleTimeout = Duration(seconds: 4);

  final GetQiblaDirectionUseCase _getQiblaDirection;
  final WatchCompassHeadingUseCase _watchCompassHeading;

  final HeadingFilter _filter = HeadingFilter();
  StreamSubscription<double>? _headingSubscription;
  Timer? _firstSampleTimer;

  QiblaBloc(this._getQiblaDirection, this._watchCompassHeading)
    : super(const QiblaInitial()) {
    on<QiblaStarted>(_onStarted);
    on<QiblaHeadingReceived>(_onHeadingReceived);
    on<QiblaSensorFailed>(_onSensorFailed);
  }

  Future<void> _onStarted(QiblaStarted event, Emitter<QiblaState> emit) async {
    _stopCompass();
    emit(const QiblaLoading());

    final result = await _getQiblaDirection(const NoParams());
    result.fold(
      (failure) {
        final kind = failure.code == 'LOCATION_UNAVAILABLE'
            ? QiblaErrorKind.locationUnavailable
            : QiblaErrorKind.custom;
        emit(QiblaError(failure.message, kind: kind));
      },
      (direction) {
        emit(QiblaLoaded(direction: direction));
        _startCompass();
      },
    );
  }

  void _onHeadingReceived(
    QiblaHeadingReceived event,
    Emitter<QiblaState> emit,
  ) {
    final current = state;
    if (current is! QiblaLoaded) return;

    emit(current.copyWith(heading: _filter.add(event.heading)));
  }

  void _onSensorFailed(QiblaSensorFailed event, Emitter<QiblaState> emit) {
    _stopCompass();
    emit(QiblaError(event.message, kind: event.kind));
  }

  void _startCompass() {
    _filter.reset();
    _firstSampleTimer = Timer(_firstSampleTimeout, () {
      if (isClosed) return;
      add(const QiblaSensorFailed('', kind: QiblaErrorKind.sensorTimeout));
    });

    _headingSubscription = _watchCompassHeading().listen(
      (heading) {
        if (isClosed) return;
        _firstSampleTimer?.cancel();
        _firstSampleTimer = null;
        add(QiblaHeadingReceived(heading));
      },
      onError: (Object error) {
        if (isClosed) return;
        if (error is PlatformException && error.code == 'COMPASS_UNAVAILABLE') {
          add(
            const QiblaSensorFailed('', kind: QiblaErrorKind.sensorUnavailable),
          );
          return;
        }
        final message = error is PlatformException ? error.message : null;
        add(
          message != null
              ? QiblaSensorFailed(message)
              : const QiblaSensorFailed(
                  '',
                  kind: QiblaErrorKind.sensorUnavailable,
                ),
        );
      },
    );
  }

  void _stopCompass() {
    _firstSampleTimer?.cancel();
    _firstSampleTimer = null;
    _headingSubscription?.cancel();
    _headingSubscription = null;
  }

  @override
  Future<void> close() {
    _stopCompass();
    return super.close();
  }
}
