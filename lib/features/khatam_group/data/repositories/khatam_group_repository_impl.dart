import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../domain/entities/group_changed_event.dart';
import '../../domain/entities/group_invitation.dart';
import '../../domain/entities/group_invite.dart';
import '../../domain/entities/group_session_created_result.dart';
import '../../domain/entities/group_user.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../../domain/entities/khatam_group_archive_summary.dart';
import '../../domain/entities/khatam_relay_slot.dart';
import '../../domain/repositories/khatam_group_repository.dart';
import '../../../khatam/domain/entities/reading_session.dart';
import '../../../khatam/domain/entities/khatam_schedule_share_summary.dart';
import '../../domain/services/khatam_group_widget_data_service.dart';
import '../datasources/khatam_group_remote_data_source.dart';

/// Implementasi repository Khatam Bareng — merapikan DTO → entity domain.
@LazySingleton(as: KhatamGroupRepository)
class KhatamGroupRepositoryImpl implements KhatamGroupRepository {
  final KhatamGroupRemoteDataSource _remote;
  final KhatamGroupWidgetDataService _widgetData;
  final StreamController<GroupSessionCreatedResult> _sessionCreatedController =
      StreamController<GroupSessionCreatedResult>.broadcast();

  /// Siaran perubahan grup lintas layar. Satu kanal untuk semua jenis mutasi:
  /// pendengar (dashboard Home) cukup menyegarkan diri, tidak perlu tahu jenis
  /// perubahannya. Jenisnya tetap dibawa di [GroupChangedEvent.kind] untuk
  /// pendengar yang butuh reaksi lebih spesifik.
  final StreamController<GroupChangedEvent> _groupChangedController =
      StreamController<GroupChangedEvent>.broadcast();

  KhatamGroupRepositoryImpl(this._remote, this._widgetData);

  /// Pancarkan kabar perubahan, aman walau belum ada pendengar (broadcast) dan
  /// walau controller sudah ditutup saat pembongkaran.
  void _announce(GroupChangedEvent event) {
    _syncWidget(event);
    if (!_groupChangedController.isClosed) {
      _groupChangedController.add(event);
    }
  }

  /// Widget ditulis hanya saat grup lengkap tersedia; keluar/hapus
  /// mengosongkannya. `progressChanged` tanpa grup dibiarkan — Home menyusul
  /// dengan `getMyGroup()` yang menulis snapshot terbaru.
  void _syncWidget(GroupChangedEvent event) {
    final group = event.group;
    if (group != null) {
      unawaited(_widgetData.sync(group));
    } else if (event.kind == GroupChangeKind.left ||
        event.kind == GroupChangeKind.deleted) {
      unawaited(_widgetData.clear());
    }
  }

  @override
  Stream<GroupSessionCreatedResult> get onGroupSessionCreated =>
      _sessionCreatedController.stream;

  @override
  Stream<GroupChangedEvent> get onGroupChanged =>
      _groupChangedController.stream;

  @override
  Future<KhatamGroup?> getMyGroup() async {
    final group = await _remote.getMyGroup();
    await _widgetData.sync(group);
    return group;
  }

  @override
  Future<KhatamGroup> createGroup(CreateGroupParams params) async {
    final group = await _remote.createGroup(params);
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
  Future<GroupDetail> getGroupDetail(String groupId) =>
      _remote.getGroupDetail(groupId);

  @override
  Future<RelaySlotPage> getGroupRelaySlots(
    String groupId, {
    int page = 1,
    int limit = 20,
    String status = 'all',
    String? date,
    bool mine = false,
    String sort = 'oldest',
  }) => _remote.getGroupRelaySlots(
    groupId,
    page: page,
    limit: limit,
    status: status,
    date: date,
    mine: mine,
    sort: sort,
  );

  @override
  Future<KhatamGroup> startGroup(
    String groupId, {
    bool force = false,
    bool startNow = false,
  }) async {
    final group = await _remote.startGroup(
      groupId,
      force: force,
      startNow: startNow,
    );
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
  Future<KhatamRelaySlot> takeRelaySlot(String groupId, String slotId) =>
      _remote.takeRelaySlot(groupId, slotId);

  @override
  Future<GroupDetail> regenerateGroupRelaySlots(String groupId) =>
      _remote.regenerateGroupRelaySlots(groupId);

  @override
  Future<GroupInvite> getGroupInvite(String groupId) =>
      _remote.getGroupInvite(groupId);

  @override
  Future<GroupInvite> closeGroupInvite(String groupId) =>
      _remote.closeGroupInvite(groupId);

  @override
  Future<GroupInvite> reopenGroupInvite(String groupId) =>
      _remote.reopenGroupInvite(groupId);

  @override
  Future<JoinGroupResult> joinGroup(JoinGroupParams params) async {
    final result = await _remote.joinGroup(params);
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
    final group = await _remote.updateGroup(params);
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
  Future<bool> setGroupConsent(String groupId, bool visibilityOn) =>
      _remote.setGroupConsent(groupId, visibilityOn);

  @override
  Future<void> leaveGroup(String groupId) async {
    await _remote.leaveGroup(groupId);
    _announce(GroupChangedEvent(kind: GroupChangeKind.left, groupId: groupId));
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    await _remote.deleteGroup(groupId);
    _announce(
      GroupChangedEvent(kind: GroupChangeKind.deleted, groupId: groupId),
    );
  }

  @override
  Future<KhatamGroup> restoreGroup(String groupId) async {
    final group = await _remote.restoreGroup(groupId);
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
  }) => _remote.searchGroupUsers(query, excludeIds: excludeIds);

  @override
  Future<List<GroupInvitation>> getMyInvitations() =>
      _remote.getMyInvitations();

  @override
  Future<KhatamGroup> acceptGroupInvitation(String groupId) async {
    final group = await _remote.acceptGroupInvitation(groupId);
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
  Future<void> rejectGroupInvitation(String groupId) =>
      _remote.rejectGroupInvitation(groupId);

  @override
  Future<KhatamGroupAnalytics> getGroupAnalytics(
    String groupId, {
    int? month,
    int? year,
    String? weekStart,
  }) => _remote.getGroupAnalytics(
    groupId,
    month: month,
    year: year,
    weekStart: weekStart,
  );

  @override
  Future<KhatamMemberRelayAnalytics> getMemberRelayAnalytics(
    String groupId,
    String userId,
  ) => _remote.getMemberRelayAnalytics(groupId, userId);

  @override
  Future<List<KhatamGroupArchiveSummary>> getGroupHistory() =>
      _remote.getGroupHistory();

  @override
  Future<GroupHistoryDetail> getGroupHistoryDetail(String groupId) =>
      _remote.getGroupHistoryDetail(groupId);

  @override
  Future<GroupSessionCreatedResult> createGroupReadingSession(
    CreateGroupReadingSessionParams params,
  ) async {
    final result = await _remote.createGroupReadingSession(params);
    if (!_sessionCreatedController.isClosed) {
      _sessionCreatedController.add(result);
    }
    // Progres kolektif ikut berubah saat sesi baru dicatat — pancarkan juga di
    // kanal perubahan grup supaya kartu di dashboard ikut mutakhir.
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
  ) => _remote.getGroupReadingSessions(groupId, slotId);

  @override
  Future<KhatamScheduleShareSummary> getRelaySlotShareSummary(
    String groupId,
    String slotId,
  ) => _remote.getRelaySlotShareSummary(groupId, slotId);
}
