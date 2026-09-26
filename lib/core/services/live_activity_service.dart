import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class LiveActivityService {
  static const MethodChannel _channel = MethodChannel(
    'com.qurafy.app/live_activity',
  );

  bool get _isIos => Platform.isIOS;

  bool isStart = false;

  Future<void> startPhysicalTimer({
    required String scheduleId,
    required int startTimeMillis,
    required String planTitle,
    required String dayInfo,
    required String startSurahName,
    required int startVerse,
    required String endSurahName,
    required int endVerse,
  }) async {
    if (!_isIos || isStart) return;

    try {
      debugPrint(
        '[LiveActivityService] Invoking startTimer for $scheduleId: $planTitle, $dayInfo ($startSurahName $startVerse → $endSurahName $endVerse)',
      );
      await _channel.invokeMethod('startTimer', {
        'scheduleId': scheduleId,
        'startTimeMillis': startTimeMillis,
        'planTitle': planTitle,
        'dayInfo': dayInfo,
        'startSurahName': startSurahName,
        'startVerse': startVerse,
        'endSurahName': endSurahName,
        'endVerse': endVerse,
      });
      isStart = true;
    } catch (e) {
      debugPrint('[LiveActivityService] Error starting Live Activity: $e');
    }
  }

  Future<void> pausePhysicalTimer({
    required int elapsedSeconds,
    String targetTitle = '',
  }) async {
    if (!_isIos && !isStart) return;

    try {
      await _channel.invokeMethod('pauseTimer', {
        'elapsedSeconds': elapsedSeconds,
        'targetTitle': targetTitle,
      });
      isStart = false;
    } catch (e) {
      debugPrint('[LiveActivityService] Error pausing Live Activity: $e');
    }
  }

  Future<void> resumePhysicalTimer({
    required int elapsedSeconds,
    required int newStartTimeMillis,
    String targetTitle = '',
  }) async {
    if (!_isIos && isStart) return;

    try {
      await _channel.invokeMethod('resumeTimer', {
        'elapsedSeconds': elapsedSeconds,
        'newStartTimeMillis': newStartTimeMillis,
        'targetTitle': targetTitle,
      });
      isStart = true;
    } catch (e) {
      debugPrint('[LiveActivityService] Error resuming Live Activity: $e');
    }
  }

  Future<void> endPhysicalTimer() async {
    if (!_isIos && !isStart) return;

    try {
      await _channel.invokeMethod('endTimer');
      isStart = false;
    } catch (e) {
      debugPrint('[LiveActivityService] Error ending Live Activity: $e');
    }
  }
}
