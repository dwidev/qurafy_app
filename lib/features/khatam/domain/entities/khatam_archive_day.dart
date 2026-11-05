import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';
import '../../../quran/domain/entities/position.dart';
import 'schedule_reflection.dart';

class KhatamArchiveDay extends Equatable {
  const KhatamArchiveDay({
    required this.scheduleId,
    required this.dayNumber,
    required this.scheduledDate,
    required this.startPosition,
    required this.endPosition,
    required this.status,
    required this.sessions,
    this.reflection,
  });

  final String scheduleId;
  final int dayNumber;
  final DateTime scheduledDate;
  final Position startPosition;
  final Position? endPosition;
  final String? status;
  final List<KhatamArchiveSession> sessions;

  /// Tadabbur hari ini. Unik per **hari** (schedule), bukan per sesi, jadi
  /// paling banyak satu. `null` bila hari itu tidak punya refleksi tersimpan.
  ///
  /// `feelingEmoji` dan `feelingLabel` adalah mood plaintext; `encryptedContent`
  /// dan `encryptionIv` adalah ciphertext badan refleksi yang **tidak pernah**
  /// didekripsi server — klien yang membuka.
  final ScheduleReflection? reflection;

  /// Apakah hari ini punya refleksi dengan mood yang bisa ditampilkan.
  bool get hasReflection => reflection != null;

  @override
  List<Object?> get props => [
    scheduleId,
    dayNumber,
    scheduledDate,
    startPosition,
    endPosition,
    status,
    sessions,
    reflection,
  ];
}

class KhatamArchiveSession extends Equatable {
  const KhatamArchiveSession({
    required this.sessionId,
    required this.sessionNumber,
    required this.startPosition,
    required this.endPosition,
    required this.startedAt,
    required this.endedAt,
    required this.duration,
    this.prayerWindow,
  });

  final String sessionId;
  final int sessionNumber;
  final Position startPosition;
  final Position? endPosition;
  final DateTime startedAt;
  final DateTime? endedAt;

  /// Durasi sesi (`duration` di contract). `null` bila tidak tercatat —
  /// blok `duration` memang dihilangkan (`omitempty`), bukan dikirim nol.
  final ReadingDuration? duration;

  /// Window sholat saat sesi **dimulai**, dihitung server dari [startedAt] pada
  /// timezone pengguna: `subuh`, `dhuha`, `dzuhur`, `ashar`, `maghrib`,
  /// `isya`, atau `night`. `null` bila tidak tercatat.
  final String? prayerWindow;

  @override
  List<Object?> get props => [
    sessionId,
    sessionNumber,
    startPosition,
    endPosition,
    startedAt,
    endedAt,
    duration,
    prayerWindow,
  ];
}
