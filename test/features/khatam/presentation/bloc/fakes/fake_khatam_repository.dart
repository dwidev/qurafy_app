import 'package:qurafy_app/core/utils/reading_duration.dart';

import 'dart:async';

import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive_detail.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive_pagination.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive_share_summary.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule_share_summary.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedules_pagination.dart';
import 'package:qurafy_app/features/khatam/domain/entities/pause_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/plan_created_notification.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';
import 'package:qurafy_app/features/khatam/domain/entities/resume_result.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

/// Posisi contoh — awal mushaf.
const Position sampleStartPosition = Position(
  page: 1,
  surah: 1,
  verse: 1,
  juz: 1,
  surahNameId: 'Al-Fatihah',
  surahNameArabic: 'الفاتحة',
);

/// Satu arsip khatam yang sudah selesai.
///
/// Nilai bawaannya sengaja "khas": judul panjang dan angka besar, supaya kartu
/// arsip benar-benar diuji pada lebar sempit (judul bisa terpotong, metrik
/// tetap muat).
KhatamArchive sampleArchive({
  String planId = 'plan-1',
  String title = 'Khatam Ramadhan',
  DateTime? startDate,
  DateTime? completedAt,
  int totalDays = 30,
  int totalReadingSeconds = 45000,
  int pagesRead = 604,
  String startingSurahName = 'Al-Fatihah',
  String startSource = 'manual',
  int? adjustmentCount,
}) => KhatamArchive(
  planId: planId,
  title: title,
  startPosition: sampleStartPosition,
  startSource: startSource,
  startDate: startDate ?? DateTime(2026, 9, 6),
  completedAt: completedAt ?? DateTime.utc(2026, 10, 6),
  totalDays: totalDays,
  // Test tetap memberi detik (lebih mudah ditulis); diubah ke objek durasi
  // memakai aturan contract: minutes = round(sec/60), hours = round(min/60).
  totalReading: ReadingDuration(
    seconds: totalReadingSeconds,
    minutes: (totalReadingSeconds / 60).round(),
    hours: ((totalReadingSeconds / 60).round() / 60 * 10).round() / 10,
  ),
  pagesRead: pagesRead,
  startingSurah: KhatamStartingSurah(number: 1, name: startingSurahName),
  adjustmentCount: adjustmentCount,
);

/// Repository palsu serba-bisa untuk `KhatamRepository`.
///
/// Hanya bagian arsip yang benar-benar diisi; sisanya mengembalikan nilai
/// minimal supaya kelas ini bisa dipakai sebagai pengganti repository asli di
/// layar mana pun pada fitur Khatam. Pola ini meniru
/// `FakeKhatamGroupRepository`.
class FakeKhatamRepository implements KhatamRepository {
  /// Arsip yang dikembalikan `getKhatamArchives` untuk halaman 1.
  List<KhatamArchive> archives = const [];

  /// Respons per-halaman: `page → KhatamArchivePagination`. Menang atas
  /// [archives] bila halaman yang diminta ada di peta.
  Map<int, KhatamArchivePagination> archivePages = {};

  /// Galat yang dilempar `getKhatamArchives`, bila diisi.
  Object? archivesError;

  /// Bila diisi, `getKhatamArchives` menunggu gate ini — kontrol penuh atas
  /// kapan data tiba (untuk menguji skeleton/loading).
  Completer<void>? archivesGate;

  KhatamArchiveDetail? archiveDetail;
  List<int> exportedCsv = const [];
  KhatamArchiveShareSummary? shareSummary;

  int getArchivesCalls = 0;
  int? lastArchivesPage;
  int? lastArchivesLimit;
  String? lastArchivePlanId;

  final StreamController<CompleteScheduleResult> _scheduleCompleted =
      StreamController<CompleteScheduleResult>.broadcast();
  final StreamController<String> _planCancelled =
      StreamController<String>.broadcast();
  final StreamController<KhatamPlan> _planUpdated =
      StreamController<KhatamPlan>.broadcast();
  final StreamController<ReadingSession> _sessionCreated =
      StreamController<ReadingSession>.broadcast();

  // ── Arsip ────────────────────────────────────────────────────────────────

  @override
  Future<KhatamArchivePagination> getKhatamArchives({
    required int page,
    int limit = 10,
  }) async {
    getArchivesCalls++;
    lastArchivesPage = page;
    lastArchivesLimit = limit;
    if (archivesGate != null) await archivesGate!.future;
    if (archivesError != null) throw archivesError!;
    final perPage = archivePages[page];
    if (perPage != null) return perPage;
    return KhatamArchivePagination(
      archives: page == 1 ? archives : const [],
      page: page,
      limit: limit,
      totalItems: archives.length,
      totalPages: 1,
      hasNextPage: false,
    );
  }

  @override
  Future<KhatamArchiveDetail> getKhatamArchive(String planId) async {
    lastArchivePlanId = planId;
    return archiveDetail ??
        KhatamArchiveDetail(
          archive: sampleArchive(planId: planId),
          readingDays: const [],
        );
  }

  @override
  Future<List<int>> exportKhatamArchives() async => exportedCsv;

  @override
  Future<KhatamArchiveShareSummary> getKhatamArchiveShareSummary(
    String planId,
  ) async {
    lastArchivePlanId = planId;
    return shareSummary ??
        KhatamArchiveShareSummary(
          startDate: DateTime(2026, 9, 6),
          completedAt: DateTime(2026, 10, 6),
          totalDays: 30,
          // Share summary (§3.18) kini juga memakai objek durasi.
          totalReading: const ReadingDuration(
            seconds: 45000,
            minutes: 750,
            hours: 12.5,
          ),
          pagesRead: 604,
          startingSurah: const KhatamStartingSurah(
            number: 1,
            name: 'Al-Fatihah',
          ),
        );
  }

  // ── Bagian lain: nilai minimal, tak dipakai layar arsip ──────────────────

  @override
  Future<KhatamScheduleShareSummary> getScheduleShareSummary(
    String scheduleId,
  ) async {
    return const KhatamScheduleShareSummary(
      dayNumber: 1,
      startPosition: sampleStartPosition,
      endPosition: sampleStartPosition,
      sourceName: 'Test',
    );
  }

  @override
  Stream<CompleteScheduleResult> get onScheduleCompleted =>
      _scheduleCompleted.stream;

  @override
  Stream<String> get onPlanCancelled => _planCancelled.stream;

  @override
  Stream<KhatamPlan> get onPlanUpdated => _planUpdated.stream;

  @override
  Stream<ReadingSession> get onSessionCreated => _sessionCreated.stream;

  @override
  Future<
    ({
      KhatamPlan plan,
      KhatamSchedule? currentSchedule,
      KhatamProgress? progress,
    })?
  >
  getActivePlan({bool forceRefresh = false}) async => null;

  @override
  Future<KhatamSchedule?> getTodaySchedule() async => null;

  @override
  Future<
    ({
      KhatamPlan plan,
      List<KhatamSchedule> schedules,
      PlanCreatedNotification? firstPlanNotification,
    })
  >
  createPlan(CreatePlanParams params) async => throw UnimplementedError();

  @override
  Future<KhatamOverview> getPlanOverview({String? planId}) async =>
      throw UnimplementedError();

  @override
  Future<KhatamSchedulesPagination> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
    String status = 'all',
    String? from,
  }) async => const KhatamSchedulesPagination.empty();

  @override
  Future<CompleteScheduleResult> completeSchedule(
    CompleteScheduleParams params,
  ) async => throw UnimplementedError();

  @override
  Future<ReadingSession> createReadingSession(
    CreateReadingSessionParams params,
  ) async => throw UnimplementedError();

  @override
  Future<List<ReadingSession>> getScheduleSessions(String scheduleId) async =>
      const [];

  @override
  Future<KhatamPlan> regeneratePlan(
    String planId,
    String targetDate,
    String operation,
  ) async => throw UnimplementedError();

  @override
  Future<PauseResult> pausePlan(PausePlanParams params) async =>
      throw UnimplementedError();

  @override
  Future<ResumeResult> resumePlan(ResumePlanParams params) async =>
      throw UnimplementedError();

  @override
  Future<void> cancelPlan(String planId) async {}

  @override
  void clearCache() {}
}
