import 'dart:async';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Perekam lafalan untuk mode hafalan.
///
/// Membungkus mikrofon asli + stream amplitudo. Penentuan kata yang tersingkap
/// tetap di layer presentasi dan **mengikuti energi suara** (bukan ASR/fonem).
class HifzRecitationRecorder {
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Amplitude>? _amplitudeSub;
  bool _recording = false;
  DateTime? _startedAt;

  bool get isRecording => _recording;

  /// Mulai merekam. `false` = izin mikrofon ditolak.
  ///
  /// [onLevel] dipanggil tiap ~100 ms dengan level dBFS.
  Future<bool> start({required void Function(double db) onLevel}) async {
    if (!await _recorder.hasPermission()) return false;

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/hifz_recitation_'
        '${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(const RecordConfig(), path: path);
    _recording = true;
    _startedAt = DateTime.now();

    _amplitudeSub = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 100))
        .listen((amp) {
          // dBFS (negatif; makin dekat 0 makin keras).
          onLevel(amp.current);
        });

    return true;
  }

  /// Hentikan rekaman dan kembalikan durasinya.
  Future<Duration> stop() async {
    final duration = _startedAt == null
        ? Duration.zero
        : DateTime.now().difference(_startedAt!);
    _startedAt = null;

    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    if (_recording) {
      _recording = false;
      await _recorder.stop();
    }
    return duration;
  }

  Future<void> dispose() async {
    await stop();
    await _recorder.dispose();
  }
}
