import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/qibla/domain/entities/qibla_direction.dart';
import 'package:qurafy_app/features/qibla/domain/usecases/get_qibla_direction_use_case.dart';
import 'package:qurafy_app/features/qibla/domain/usecases/watch_compass_heading_use_case.dart';
import 'package:qurafy_app/features/qibla/presentation/bloc/qibla_bloc.dart';
import 'package:qurafy_app/features/qibla/presentation/bloc/qibla_event.dart';
import 'package:qurafy_app/features/qibla/presentation/bloc/qibla_state.dart';

class _MockGetQiblaDirection extends Mock implements GetQiblaDirectionUseCase {}

class _MockWatchCompassHeading extends Mock
    implements WatchCompassHeadingUseCase {}

/// Sensor bisa mengirim sampel yang sudah terlanjur dijadwalkan setelah
/// `cancel()` dipanggil, jadi stream palsu ini sengaja mengabaikan cancel.
class _LateHeadingStream extends Stream<double> {
  void Function(double heading)? _onData;
  void Function(Object error)? _onError;

  @override
  StreamSubscription<double> listen(
    void Function(double event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    _onData = onData;
    _onError = onError is void Function(Object) ? onError : null;
    return _NoOpSubscription();
  }

  void emitHeading(double heading) => _onData?.call(heading);

  void emitError(Object error) => _onError?.call(error);
}

class _NoOpSubscription implements StreamSubscription<double> {
  @override
  Future<void> cancel() async {}

  @override
  void onData(void Function(double)? handleData) {}

  @override
  void onError(Function? handleError) {}

  @override
  void onDone(void Function()? handleDone) {}

  @override
  void pause([Future<void>? resumeSignal]) {}

  @override
  void resume() {}

  @override
  bool get isPaused => false;

  @override
  Future<E> asFuture<E>([E? futureValue]) => Completer<E>().future;
}

void main() {
  late _MockGetQiblaDirection getDirection;
  late _MockWatchCompassHeading watchHeading;
  late _LateHeadingStream headings;

  const direction = QiblaDirection(
    locationName: 'Jakarta, ID',
    latitude: -6.2,
    longitude: 106.8,
    bearing: 295.0,
  );

  setUp(() {
    getDirection = _MockGetQiblaDirection();
    watchHeading = _MockWatchCompassHeading();
    headings = _LateHeadingStream();

    when(() => getDirection(const NoParams()))
        .thenAnswer((_) async => const Right(direction));
    when(() => watchHeading()).thenAnswer((_) => headings);
  });

  test('ignores heading that arrives after the bloc is closed', () async {
    final bloc = QiblaBloc(getDirection, watchHeading);
    bloc.add(const QiblaStarted());
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state, isA<QiblaLoaded>());

    await bloc.close();
    headings.emitHeading(10.0);
    headings.emitError(Exception('late error'));
  });
}
