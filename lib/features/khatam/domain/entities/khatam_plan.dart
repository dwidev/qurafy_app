// ignore_for_file: prefer_initializing_formals

import 'package:equatable/equatable.dart';

import 'khatam_excluded_range.dart';
import 'plan_pause.dart';
import '../../../quran/domain/entities/position.dart';

class KhatamPlan extends Equatable {
  final String id;
  final String userId;
  final String name;
  final Position startPosition;
  final String startSource;
  final DateTime? _startDate;
  final DateTime? _targetDate;
  final String status;
  final DateTime? completedDate;

  /// Mode Jeda (`docs/mode-jeda.md` §2.2). Jeda bukan status rencana: [status]
  /// tetap `active` selama dijeda, dan jeda tidak pernah jadi rencana kedua.
  final bool isPaused;
  final DateTime? pausedUntil;
  final List<PlanPause> pauses;

  final int? _targetDays;
  final int? _currentDay;
  final int? _totalPages;
  final int? _readPages;
  final bool? _isFullKhatam;

  /// Berapa kali Smart Recovery pernah dipakai pada plan ini. Di paket Gratis
  /// counter ini sejalan dengan kuota; di Pro hanya telemetri
  /// (`docs/smart-recover-free-vs-pro.md` §3.3).
  final int smartRecoveryCount;

  /// Pemakaian Smart Recovery terakhir. Dasar perhitungan kapan kuota Gratis
  /// kembali tersedia (window rolling 7 hari, §5.2).
  final DateTime? lastSmartRecoveryAt;

  /// Jumlah hari yang dikecualikan menurut server, dan rentang tanggalnya.
  /// Server mengisi ini dari siklus haid aktif; jadwal di dalamnya berstatus
  /// `excluded`. Tanggal konkret diturunkan dari [excludedRanges].
  final int excludedDays;
  final List<KhatamExcludedRange> excludedRanges;

  const KhatamPlan({
    required this.id,
    this.userId = '',
    String? name,
    String? title,
    this.startPosition = const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    this.startSource = 'manual',
    DateTime? startDate,
    DateTime? targetDate,
    this.status = 'active',
    this.completedDate,
    this.isPaused = false,
    this.pausedUntil,
    this.pauses = const [],
    int? targetDays,
    int? currentDay,
    int? totalPages,
    int? readPages,
    bool? isFullKhatam,
    this.smartRecoveryCount = 0,
    this.lastSmartRecoveryAt,
    this.excludedDays = 0,
    this.excludedRanges = const [],
  }) : name = name ?? title ?? 'Target Khatam',
       _startDate = startDate,
       _targetDate = targetDate,
       _targetDays = targetDays,
       _currentDay = currentDay,
       _totalPages = totalPages,
       _readPages = readPages,
       _isFullKhatam = isFullKhatam;

  KhatamPlan copyWith({
    String? id,
    String? userId,
    String? name,
    Position? startPosition,
    String? startSource,
    DateTime? startDate,
    DateTime? targetDate,
    String? status,
    DateTime? completedDate,
    bool? isPaused,
    DateTime? pausedUntil,
    List<PlanPause>? pauses,
    int? targetDays,
    int? currentDay,
    int? totalPages,
    int? readPages,
    bool? isFullKhatam,
    int? smartRecoveryCount,
    DateTime? lastSmartRecoveryAt,
    bool clearLastSmartRecoveryAt = false,
    int? excludedDays,
    List<KhatamExcludedRange>? excludedRanges,
  }) {
    return KhatamPlan(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      startPosition: startPosition ?? this.startPosition,
      startSource: startSource ?? this.startSource,
      startDate: startDate ?? _startDate,
      targetDate: targetDate ?? _targetDate,
      status: status ?? this.status,
      completedDate: completedDate ?? this.completedDate,
      isPaused: isPaused ?? this.isPaused,
      pausedUntil: pausedUntil ?? this.pausedUntil,
      pauses: pauses ?? this.pauses,
      targetDays: targetDays ?? _targetDays,
      currentDay: currentDay ?? _currentDay,
      totalPages: totalPages ?? _totalPages,
      readPages: readPages ?? _readPages,
      isFullKhatam: isFullKhatam ?? _isFullKhatam,
      smartRecoveryCount: smartRecoveryCount ?? this.smartRecoveryCount,
      lastSmartRecoveryAt: clearLastSmartRecoveryAt
          ? null
          : (lastSmartRecoveryAt ?? this.lastSmartRecoveryAt),
      excludedDays: excludedDays ?? this.excludedDays,
      excludedRanges: excludedRanges ?? this.excludedRanges,
    );
  }

  DateTime get startDate => _startDate ?? DateTime(2026, 1, 1);
  DateTime get targetDate =>
      _targetDate ??
      (_targetDays != null
          ? startDate.add(Duration(days: _targetDays))
          : startDate.add(const Duration(days: 30)));

  String get title => name;
  int get targetDays =>
      _targetDays ?? targetDate.difference(startDate).inDays + 1;
  int get currentDay => _currentDay ?? 1;
  int get totalPages => _totalPages ?? 604;
  int get readPages => _readPages ?? 0;

  /// Khatam penuh 30 juz (mulai dari Al-Fatihah ayat 1) vs melanjutkan bacaan
  /// sebelumnya. Utamakan nilai dari server; bila tidak terkirim, turunkan dari
  /// [startPosition] (surah 1 & ayat 1 = full khatam).
  bool get isFullKhatam =>
      _isFullKhatam ?? (startPosition.surah == 1 && startPosition.verse == 1);

  /// Status `upcoming` adalah status **turunan** (`docs/api-contract.md` §3.2):
  /// plan dengan `startDate` di masa depan dilaporkan `upcoming`, tetapi tetap
  /// **menempati slot aktif** — pengguna tidak bisa membuat plan baru. Karena
  /// itu [isActive] juga menganggap `upcoming` sebagai aktif, walau aksi yang
  /// mensyaratkan plan benar-benar berjalan (pause) ditolak server.
  bool get isUpcoming => status == 'upcoming';

  bool get isActive => status == 'active' || status == 'upcoming';
  bool get isCompleted => status == 'completed';
  bool get hasPauseHistory => pauses.isNotEmpty;

  /// Jeda yang sudah lewat tanggal selesainya tetapi belum dilanjutkan. Server
  /// melanjutkan sendiri saat ada request berikutnya, jadi keadaan ini biasanya
  /// hanya terlihat sekali.
  bool get isPauseOverdue {
    final until = pausedUntil;
    if (!isPaused || until == null) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(until.year, until.month, until.day).isBefore(today);
  }

  /// Seluruh hari jeda yang menggeser target: shift yang sudah tercatat pada
  /// jeda selesai, ditambah rentang jeda yang masih berjalan.
  int get totalPauseShiftDays =>
      pauses.fold<int>(0, (sum, pause) => sum + pause.effectiveShiftDays);

  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// Apakah [date] termasuk hari yang dikecualikan.
  bool isExcludedOn(DateTime date) =>
      excludedRanges.any((range) => range.covers(date));

  /// Daftar tanggal (`yyyy-MM-dd`) di dalam seluruh rentang, dipakai UI yang
  /// butuh tanggal konkret ketimbang rentang.
  List<String> get excludedDates => [
    for (final range in excludedRanges)
      for (
        var day = DateTime(
          range.startDate.year,
          range.startDate.month,
          range.startDate.day,
        );
        !day.isAfter(
          DateTime(range.endDate.year, range.endDate.month, range.endDate.day),
        );
        day = day.add(const Duration(days: 1))
      )
        dateKey(day),
  ];

  /// Rentang pengecualian yang masih berjalan atau akan datang, dipakai untuk
  /// memberi tahu pengguna bahwa rencana dijeda otomatis.
  KhatamExcludedRange? activeExcludedRange([DateTime? now]) {
    final today = now ?? DateTime.now();
    final key = DateTime(today.year, today.month, today.day);
    for (final range in excludedRanges) {
      final end = DateTime(
        range.endDate.year,
        range.endDate.month,
        range.endDate.day,
      );
      if (!end.isBefore(key)) return range;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    name,
    startPosition,
    startSource,
    startDate,
    targetDate,
    status,
    completedDate,
    isPaused,
    pausedUntil,
    pauses,
    _targetDays,
    _currentDay,
    _totalPages,
    _readPages,
    _isFullKhatam,
    smartRecoveryCount,
    lastSmartRecoveryAt,
    excludedDays,
    excludedRanges,
  ];
}
