import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/position.dart';

/// Cakupan sebuah sesi membaca pada riwayat.
///
/// Backend (contract §8.1) mengirim `scope` per item `recentSessions`:
/// `"personal"` untuk tilawah pribadi, `"group"` untuk sesi Khatam Bareng.
enum RecentSessionScope {
  personal('personal'),
  group('group');

  const RecentSessionScope(this.wire);

  /// Nilai mentah dari API.
  final String wire;

  /// Parsing toleran: nilai tak dikenal dianggap [personal] (perilaku klien
  /// lama yang belum mengenal `scope`).
  static RecentSessionScope fromWire(Object? value) {
    return RecentSessionScope.values.firstWhere(
      (scope) => scope.wire == value,
      orElse: () => RecentSessionScope.personal,
    );
  }
}

class RecentSessionItem extends Equatable {
  final String id;

  /// `"personal"` (pribadi) atau `"group"` (Khatam Bareng).
  final RecentSessionScope scope;
  final String? planId;
  final String? scheduleId;
  final String title;
  final int? dayNumber;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final int durationMinutes;
  final Position? startPosition;
  final Position? endPosition;
  final int pagesRead;
  final int versesRead;
  final bool isCompleted;

  const RecentSessionItem({
    required this.id,
    this.scope = RecentSessionScope.personal,
    this.planId,
    this.scheduleId,
    required this.title,
    this.dayNumber,
    required this.startedAt,
    this.endedAt,
    required this.durationSeconds,
    required this.durationMinutes,
    this.startPosition,
    this.endPosition,
    required this.pagesRead,
    required this.versesRead,
    required this.isCompleted,
  });

  bool get isGroup => scope == RecentSessionScope.group;

  @override
  List<Object?> get props => [
    id,
    scope,
    planId,
    scheduleId,
    title,
    dayNumber,
    startedAt,
    endedAt,
    durationSeconds,
    durationMinutes,
    startPosition,
    endPosition,
    pagesRead,
    versesRead,
    isCompleted,
  ];
}
