import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/services/audio/audio_service_readiness.dart';

void main() {
  setUp(AudioServiceReadiness.reset);
  tearDown(AudioServiceReadiness.reset);

  test('start completes when AudioService init completes', () async {
    final handler = BaseAudioHandler();
    final started = AudioServiceReadiness.start(
      () async => handler,
      timeout: const Duration(seconds: 1),
    );

    expect(await started, isTrue);
    expect(await AudioServiceReadiness.waitUntilReady(), isTrue);
  });

  test('start returns false when init exceeds the timeout', () async {
    final completer = Completer<AudioHandler>();

    final ready = await AudioServiceReadiness.start(
      () => completer.future,
      timeout: const Duration(milliseconds: 20),
    );

    expect(ready, isFalse);

    // A late completion still marks the handler ready; the first caller only
    // got a timeout, not a permanently dead service.
    completer.complete(BaseAudioHandler());
    await Future<void>.delayed(Duration.zero);
    expect(await AudioServiceReadiness.waitUntilReady(), isTrue);
  });

  test('start returns false when init throws', () async {
    final ready = await AudioServiceReadiness.start(
      () => Future<AudioHandler>.error(StateError('no platform')),
      timeout: const Duration(seconds: 1),
    );

    expect(ready, isFalse);
    expect(await AudioServiceReadiness.waitUntilReady(), isFalse);
  });

  test('waitUntilReady is false before init is started', () async {
    expect(await AudioServiceReadiness.waitUntilReady(), isFalse);
  });

  test('start initializes only once', () async {
    var calls = 0;
    Future<AudioHandler> starter() async {
      calls++;
      return BaseAudioHandler();
    }

    await AudioServiceReadiness.start(starter);
    await AudioServiceReadiness.start(starter);

    expect(calls, 1);
  });
}
