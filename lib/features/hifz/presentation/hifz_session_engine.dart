/// Titik sambung (seam) untuk mesin audio & perekam di sesi hafalan.
///
/// Antarmuka di file ini kosong dari implementasi nyata — engine suara dan
/// koreksi ASR akan mengisinya nanti. Sesi hafalan memakai [MockAudioEngine]
/// dan [MockRecorder] (di `hifz_session_mock.dart`) selama pengembangan.
library;

/// Hasil penilaian satu kata bacaan (dari mesin koreksi).
enum RecitationWordStatus { correct, helped, incorrect, skipped }

/// Fase rekaman yang dilaporkan mesin perekam ke controller.
enum MicPhase { recording, processing }

/// Mesin pemutar audio ayat kata-per-kata.
///
/// [play] memanggil [onWord] setiap kali satu kata harus disorot, lalu
/// [onDone] saat seluruh kata selesai diputar.
abstract class HifzAudioEngine {
  Future<void> play({
    required int wordCount,
    required int startIndex,
    required double speed,
    required void Function(int index) onWord,
    required void Function() onDone,
  });

  Future<void> stop();
}

/// Mesin perekam bacaan + penerima hasil kata.
///
/// [start] melaporkan fase lewat [onPhase], hasil per kata lewat [onWord],
/// dan [onDone] saat seluruh hasil selesai diterima.
abstract class HifzRecorder {
  Future<void> start({
    required int wordCount,
    required void Function(MicPhase phase) onPhase,
    required void Function(int index, RecitationWordStatus status) onWord,
    required void Function() onDone,
  });

  Future<void> cancel();
}
