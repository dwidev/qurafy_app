import 'package:qurafy_app/core/utils/reading_duration.dart';

import 'dart:async';

import 'package:qurafy_app/features/khatam_group/domain/entities/group_changed_event.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_invitation.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_invite.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_session_created_result.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_user.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_analytics.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_archive_summary.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_reading_session.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/relay_slot_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule_share_summary.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

/// Grup contoh untuk perekaman hasil palsu.
KhatamGroup sampleGroup({
  String id = 'grp-1',
  String name = 'Khatam Keluarga',
  bool isHost = true,
  bool isStarted = true,
  DateTime? startDate,
}) => KhatamGroup(
  id: id,
  name: name,
  mode: KhatamGroupMode.estafet,
  targetDate: DateTime(2026, 10, 6),
  startDate: startDate,
  memberCount: 2,
  collectiveProgressPercent: 42,
  isHost: isHost,
  isStarted: isStarted,
);

/// Anggota contoh.
const KhatamGroupMember sampleMember = KhatamGroupMember(
  id: 'm-1',
  name: 'Kamu',
  isHost: true,
  isMe: true,
  hasConsent: true,
  progressPercent: 46,
);

/// Slot relay contoh.
KhatamRelaySlot sampleSlot({
  String id = 'slot-1',
  bool open = false,
  DateTime? date,
}) => KhatamRelaySlot(
  id: id,
  dayNumber: 1,
  date: date ?? DateTime(2026, 9, 13),
  timeRange: '05:00 – 14:00',
  verseRange: 'Al-Baqarah 41 – 60',
  status: RelayStatus.taken,
  member: open ? null : const RelaySlotMember(id: 'u-1', name: 'Kamu'),
  isOpenForRelay: open,
);

/// Undangan pending contoh (§3.20.19).
GroupInvitation sampleInvitation({
  String groupId = 'grp-1',
  String groupName = 'Khatam Keluarga',
  String hostName = 'Fahmi',
}) => GroupInvitation(
  groupId: groupId,
  groupName: groupName,
  mode: KhatamGroupMode.estafet,
  targetDate: DateTime(2026, 10, 6),
  hostId: 'u-host',
  hostName: hostName,
  invitedAt: DateTime(2026, 9, 12, 8),
  expiresAt: DateTime(2026, 9, 19, 8),
);

/// Repository palsu serba-bisa: tiap method bisa di-set lewat callback atau
/// nilai langsung. Cukup untuk menguji BLoC tanpa jaringan.
class FakeKhatamGroupRepository implements KhatamGroupRepository {
  KhatamGroup? myGroup;
  KhatamGroup? createdGroup;
  KhatamGroup? startedGroup;
  KhatamGroup? updatedGroup;
  KhatamGroup? restoredGroup;

  /// Parameter terakhir `joinGroup` — untuk memastikan `personalPlanAction`.
  JoinGroupParams? lastJoinParams;

  /// Bila diisi, `joinGroup` menunggu completer ini — untuk menguji state
  /// "sedang menghubungkan" tanpa hasil langsung.
  Completer<JoinGroupResult>? joinCompleter;

  /// Galat yang dilempar `joinGroup`.
  Object? joinError;

  GroupDetail? detail;
  RelaySlotPage? relaySlotPage;

  /// Respons per-halaman (§3.20.4): `page → RelaySlotPage`. Menang atas
  /// [relaySlotPage] bila halaman yang diminta ada di peta — untuk menguji
  /// paginasi multi-halaman dengan isi berbeda tiap halaman.
  Map<int, RelaySlotPage> relaySlotPages = {};
  GroupInvite? invite;
  GroupInvite? closedInvite;
  GroupInvite? reopenedInvite;
  JoinGroupResult? joinResult;
  List<GroupUser> userSearch = const [];
  KhatamGroupAnalytics? analytics;

  /// Tunda `getGroupAnalytics` selama ini (untuk menguji state loading).
  Duration analyticsDelay = Duration.zero;

  /// Bila diset, `getGroupAnalytics` menunggu gate ini selesai sebelum
  /// mengembalikan hasil — kontrol penuh atas kapan fetch selesai di test.
  Completer<void>? analyticsGate;

  /// Bulan/tahun/pekan terakhir yang diminta ke `getGroupAnalytics`.
  int? lastAnalyticsMonth;
  int? lastAnalyticsYear;
  String? lastAnalyticsWeekStart;

  KhatamMemberRelayAnalytics? memberRelayAnalytics;
  List<KhatamGroupArchiveSummary> history = const [];
  GroupHistoryDetail? historyDetail;

  List<GroupInvitation> invitations = const [];
  KhatamGroup? acceptedGroup;
  Object? invitationsError;
  Object? acceptInvitationError;
  Object? rejectInvitationError;

  String? lastAcceptedGroupId;
  String? lastRejectedGroupId;

  Object? takeSlotError;

  /// Galat yang dilempar `regenerateGroupRelaySlots` (§3.20.6b).
  Object? regenerateError;

  /// Galat yang dilempar `getMemberRelayAnalytics` (§3.20.14).
  Object? memberRelayAnalyticsError;

  /// Porsi yang dikembalikan `takeRelaySlot` (§3.20.6). Bila `null`, dipakai
  /// `sampleSlot(id: slotId, open: false)`.
  KhatamRelaySlot? takeSlotResult;
  Object? getDetailError;
  Object? relaySlotsError;
  Object? deleteGroupError;

  /// Bila diisi, `startGroup` melempar galat ini — untuk menguji penolakan
  /// `409 GROUP_MEMBERS_PENDING` (§3.20.5).
  Object? startError;

  /// Bila diisi, `startGroup` melempar galat ini **apa pun** nilai `force` —
  /// untuk menguji lock jadwal `409 GROUP_START_LOCKED` yang tak bisa ditembus
  /// start paksa (§3.20.5).
  Object? startForceError;

  /// Nilai `force` terakhir yang diterima `startGroup`.
  bool? lastStartForce;

  /// Nilai `startNow` terakhir yang diterima `startGroup`.
  bool? lastStartNow;

  bool deleteGroupCalled = false;
  String? lastDeleteGroupId;

  int takeSlotCalls = 0;
  int getRelaySlotsCalls = 0;
  int getDetailCalls = 0;
  int getMyGroupCalls = 0;
  int getInvitationsCalls = 0;
  int getHistoryCalls = 0;
  int? lastRelaySlotsPage;
  String? lastRelaySlotsStatus;
  bool lastRelaySlotsMine = false;
  String lastRelaySlotsSort = 'oldest';
  Set<String>? lastSearchExcludeIds;
  String? lastSearchQuery;

  /// Parameter terakhir `createGroupReadingSession` (§3.20.20).
  CreateGroupReadingSessionParams? lastCreateSessionParams;
  GroupSessionCreatedResult? createSessionResult;
  List<ReadingSession> sessions = const [];
  final StreamController<GroupSessionCreatedResult> _sessionCreatedController =
      StreamController<GroupSessionCreatedResult>.broadcast();
  final StreamController<GroupChangedEvent> _groupChangedController =
      StreamController<GroupChangedEvent>.broadcast();

  void _announce(GroupChangedEvent event) {
    if (!_groupChangedController.isClosed) {
      _groupChangedController.add(event);
    }
  }

  @override
  Future<KhatamGroup?> getMyGroup() async {
    getMyGroupCalls++;
    return myGroup;
  }

  @override
  Future<KhatamGroup> createGroup(CreateGroupParams params) async {
    final group = createdGroup ?? sampleGroup(name: params.name);
    _announce(
      GroupChangedEvent(
        kind: GroupChangeKind.created,
        groupId: group.id,
        group: group,
      ),
    );
    return group;
  }

  @override
  Future<GroupDetail> getGroupDetail(String groupId) async {
    getDetailCalls++;
    if (getDetailError != null) throw getDetailError!;
    return detail ?? _defaultDetail(groupId);
  }

  GroupDetail _defaultDetail(String groupId) => GroupDetail(
    group: sampleGroup(id: groupId),
    members: const [sampleMember],
    relaySlots: [sampleSlot()],
    // Cocokkan kontrak §3.20.3: `mySlot` selalu hadir (di sini terisi).
    mySlot: sampleSlot(),
    openRelayCount: 0,
  );

  @override
  Future<RelaySlotPage> getGroupRelaySlots(
    String groupId, {
    int page = 1,
    int limit = 20,
    String status = 'all',
    String? date,
    bool mine = false,
    String sort = 'oldest',
  }) async {
    getRelaySlotsCalls++;
    lastRelaySlotsPage = page;
    lastRelaySlotsStatus = status;
    lastRelaySlotsMine = mine;
    lastRelaySlotsSort = sort;
    if (relaySlotsError != null) throw relaySlotsError!;
    final perPage = relaySlotPages[page];
    if (perPage != null) return perPage;
    return relaySlotPage ??
        RelaySlotPage(
          slots: [sampleSlot(id: 'slot-p$page')],
          page: page,
          limit: limit,
          totalItems: 1,
          totalPages: 1,
          hasNextPage: false,
        );
  }

  @override
  Future<KhatamGroup> startGroup(
    String groupId, {
    bool force = false,
    bool startNow = false,
  }) async {
    lastStartForce = force;
    lastStartNow = startNow;
    // Lock jadwal menolak start paksa maupun biasa — hanya `startNow:true` yang
    // membuka kunci (§3.20.5).
    if (startForceError != null && !startNow) throw startForceError!;
    // Galat pending hanya saat tak dipaksa — start paksa lolos (server
    // menghapus pending lalu menjalankan grup, §3.20.5).
    if (startError != null && !force) throw startError!;
    final group = startedGroup ?? sampleGroup(id: groupId, isStarted: true);
    _announce(
      GroupChangedEvent(
        kind: GroupChangeKind.started,
        groupId: group.id,
        group: group,
      ),
    );
    return group;
  }

  @override
  Future<KhatamRelaySlot> takeRelaySlot(String groupId, String slotId) async {
    takeSlotCalls++;
    if (takeSlotError != null) throw takeSlotError!;
    return takeSlotResult ?? sampleSlot(id: slotId, open: false);
  }

  @override
  Future<GroupDetail> regenerateGroupRelaySlots(String groupId) async {
    if (regenerateError != null) throw regenerateError!;
    return detail ?? _defaultDetail(groupId);
  }

  @override
  Future<KhatamMemberRelayAnalytics> getMemberRelayAnalytics(
    String groupId,
    String userId,
  ) async {
    if (memberRelayAnalyticsError != null) throw memberRelayAnalyticsError!;
    return memberRelayAnalytics ??
        KhatamMemberRelayAnalytics(
          member: sampleMember,
          readings: const [],
          portionsDone: 0,
          portionsTaken: 0,
          versesRead: 0,
        );
  }

  @override
  Future<GroupInvite> getGroupInvite(String groupId) async =>
      invite ??
      const GroupInvite(
        code: 'QRF-8K2M',
        inviteLink: 'https://qurafy.site/join/QRF-8K2M',
        isClosed: false,
      );

  @override
  Future<GroupInvite> closeGroupInvite(String groupId) async =>
      closedInvite ??
      const GroupInvite(
        code: 'QRF-8K2M',
        inviteLink: 'https://qurafy.site/join/QRF-8K2M',
        isClosed: true,
      );

  @override
  Future<GroupInvite> reopenGroupInvite(String groupId) async =>
      reopenedInvite ??
      const GroupInvite(
        code: 'QRF-8K2M',
        inviteLink: 'https://qurafy.site/join/QRF-8K2M',
        isClosed: false,
      );

  @override
  Future<JoinGroupResult> joinGroup(JoinGroupParams params) async {
    lastJoinParams = params;
    if (joinError != null) throw joinError!;
    if (joinCompleter != null) {
      final joined = await joinCompleter!.future;
      _announce(
        GroupChangedEvent(
          kind: GroupChangeKind.joined,
          groupId: joined.group.id,
          group: joined.group,
        ),
      );
      return joined;
    }
    final result =
        joinResult ??
        JoinGroupResult(group: sampleGroup(), portionsRecalculated: false);
    _announce(
      GroupChangedEvent(
        kind: GroupChangeKind.joined,
        groupId: result.group.id,
        group: result.group,
      ),
    );
    return result;
  }

  @override
  Future<KhatamGroup> updateGroup(UpdateGroupParams params) async {
    final group =
        updatedGroup ?? sampleGroup(name: params.name ?? 'Khatam Keluarga');
    _announce(
      GroupChangedEvent(
        kind: GroupChangeKind.updated,
        groupId: group.id,
        group: group,
      ),
    );
    return group;
  }

  @override
  Future<bool> setGroupConsent(String groupId, bool visibilityOn) async =>
      visibilityOn;

  @override
  Future<void> leaveGroup(String groupId) async {
    _announce(GroupChangedEvent(kind: GroupChangeKind.left, groupId: groupId));
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    deleteGroupCalled = true;
    lastDeleteGroupId = groupId;
    if (deleteGroupError != null) throw deleteGroupError!;
    _announce(
      GroupChangedEvent(kind: GroupChangeKind.deleted, groupId: groupId),
    );
  }

  @override
  Future<KhatamGroup> restoreGroup(String groupId) async {
    final group = restoredGroup ?? sampleGroup(id: groupId);
    _announce(
      GroupChangedEvent(
        kind: GroupChangeKind.restored,
        groupId: group.id,
        group: group,
      ),
    );
    return group;
  }

  @override
  Future<List<GroupUser>> searchGroupUsers(
    String query, {
    Set<String> excludeIds = const {},
  }) async {
    lastSearchQuery = query;
    lastSearchExcludeIds = excludeIds;
    return userSearch;
  }

  @override
  Future<List<GroupInvitation>> getMyInvitations() async {
    getInvitationsCalls++;
    if (invitationsError != null) throw invitationsError!;
    return invitations;
  }

  @override
  Future<KhatamGroup> acceptGroupInvitation(String groupId) async {
    lastAcceptedGroupId = groupId;
    if (acceptInvitationError != null) throw acceptInvitationError!;
    final group = acceptedGroup ?? sampleGroup(id: groupId);
    _announce(
      GroupChangedEvent(
        kind: GroupChangeKind.joined,
        groupId: group.id,
        group: group,
      ),
    );
    return group;
  }

  @override
  Future<void> rejectGroupInvitation(String groupId) async {
    lastRejectedGroupId = groupId;
    if (rejectInvitationError != null) throw rejectInvitationError!;
  }

  @override
  Future<KhatamGroupAnalytics> getGroupAnalytics(
    String groupId, {
    int? month,
    int? year,
    String? weekStart,
  }) async {
    lastAnalyticsMonth = month;
    lastAnalyticsYear = year;
    lastAnalyticsWeekStart = weekStart;
    if (analyticsDelay > Duration.zero) {
      await Future<void>.delayed(analyticsDelay);
    }
    if (analyticsGate != null) {
      await analyticsGate!.future;
    }
    return analytics ??
        KhatamGroupAnalytics(
          progress: const [],
          slots: const KhatamSlotBreakdown(
            done: 0,
            taken: 0,
            scheduled: 0,
            missed: 0,
            open: 0,
          ),
          contributions: const [],
          memberDetails: const [],
          currentStreak: 0,
          longestStreak: 0,
          averagePortionsPerDay: 0,
          rangeStart: DateTime(2026, 9, 1),
          rangeEnd: DateTime(2026, 9, 14),
        );
  }

  @override
  Future<List<KhatamGroupArchiveSummary>> getGroupHistory() async {
    getHistoryCalls++;
    return history;
  }

  @override
  Future<GroupHistoryDetail> getGroupHistoryDetail(String groupId) async =>
      historyDetail ??
      GroupHistoryDetail(
        group: sampleGroup(id: groupId),
        members: const [sampleMember],
        summary: KhatamGroupArchiveSummary(
          group: sampleGroup(id: groupId),
          status: KhatamGroupArchiveStatus.completed,
          portionsDone: 30,
          portionsTotal: 30,
          memberCount: 2,
        ),
      );

  @override
  Future<GroupSessionCreatedResult> createGroupReadingSession(
    CreateGroupReadingSessionParams params,
  ) async {
    lastCreateSessionParams = params;
    final result =
        createSessionResult ??
        GroupSessionCreatedResult(
          session: KhatamGroupReadingSession(
            id: 'sess-1',
            groupId: params.groupId,
            slotId: params.slotId,
            start: params.start,
            end: params.end,
            startedAt: params.startedAt,
            endedAt: params.endedAt,
            duration: ReadingDuration(
              seconds: params.durationSeconds,
              minutes: (params.durationSeconds / 60).round(),
              hours:
                  ((params.durationSeconds / 60).round() / 60 * 10).round() /
                  10,
            ),
          ),
          slot: sampleSlot(id: params.slotId),
          collectiveProgressPercent: 42,
        );
    if (!_sessionCreatedController.isClosed) {
      _sessionCreatedController.add(result);
    }
    _announce(
      GroupChangedEvent(
        kind: GroupChangeKind.progressChanged,
        groupId: params.groupId,
        collectiveProgressPercent: result.collectiveProgressPercent,
      ),
    );
    return result;
  }

  @override
  Future<List<ReadingSession>> getGroupReadingSessions(
    String groupId,
    String slotId,
  ) async => sessions;

  @override
  Future<KhatamScheduleShareSummary> getRelaySlotShareSummary(
    String groupId,
    String slotId,
  ) async {
    return const KhatamScheduleShareSummary(
      dayNumber: 1,
      startPosition: Position(
        page: 1,
        surah: 1,
        verse: 1,
        juz: 1,
        surahNameId: 'Al-Fatihah',
        surahNameArabic: 'الفاتحة',
      ),
      endPosition: Position(
        page: 1,
        surah: 1,
        verse: 1,
        juz: 1,
        surahNameId: 'Al-Fatihah',
        surahNameArabic: 'الفاتحة',
      ),
      sourceName: 'Test',
    );
  }

  @override
  Stream<GroupSessionCreatedResult> get onGroupSessionCreated =>
      _sessionCreatedController.stream;

  @override
  Stream<GroupChangedEvent> get onGroupChanged =>
      _groupChangedController.stream;
}
