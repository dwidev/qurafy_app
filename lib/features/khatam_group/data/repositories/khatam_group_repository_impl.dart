import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../domain/entities/group_invitation.dart';
import '../../domain/entities/group_invite.dart';
import '../../domain/entities/group_session_created_result.dart';
import '../../domain/entities/group_user.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../../domain/entities/khatam_group_archive_summary.dart';
import '../../domain/entities/khatam_group_reading_session.dart';
import '../../domain/entities/khatam_relay_slot.dart';
import '../../domain/repositories/khatam_group_repository.dart';
import '../datasources/khatam_group_remote_data_source.dart';

/// Implementasi repository Khatam Bareng — merapikan DTO → entity domain.
@LazySingleton(as: KhatamGroupRepository)
class KhatamGroupRepositoryImpl implements KhatamGroupRepository {
  final KhatamGroupRemoteDataSource _remote;
  final StreamController<GroupSessionCreatedResult> _sessionCreatedController =
      StreamController<GroupSessionCreatedResult>.broadcast();

  KhatamGroupRepositoryImpl(this._remote);

  @override
  Stream<GroupSessionCreatedResult> get onGroupSessionCreated =>
      _sessionCreatedController.stream;

  @override
  Future<KhatamGroup?> getMyGroup() => _remote.getMyGroup();

  @override
  Future<KhatamGroup> createGroup(CreateGroupParams params) =>
      _remote.createGroup(params);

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
  }) => _remote.getGroupRelaySlots(
    groupId,
    page: page,
    limit: limit,
    status: status,
    date: date,
  );

  @override
  Future<KhatamGroup> startGroup(
    String groupId, {
    bool force = false,
    bool startNow = false,
  }) => _remote.startGroup(groupId, force: force, startNow: startNow);

  @override
  Future<KhatamRelaySlot> takeRelaySlot(String groupId, String slotId) =>
      _remote.takeRelaySlot(groupId, slotId);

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
  Future<JoinGroupResult> joinGroup(JoinGroupParams params) =>
      _remote.joinGroup(params);

  @override
  Future<KhatamGroup> updateGroup(UpdateGroupParams params) =>
      _remote.updateGroup(params);

  @override
  Future<bool> setGroupConsent(String groupId, bool visibilityOn) =>
      _remote.setGroupConsent(groupId, visibilityOn);

  @override
  Future<void> leaveGroup(String groupId) => _remote.leaveGroup(groupId);

  @override
  Future<void> deleteGroup(String groupId) => _remote.deleteGroup(groupId);

  @override
  Future<KhatamGroup> restoreGroup(String groupId) =>
      _remote.restoreGroup(groupId);

  @override
  Future<List<GroupUser>> searchGroupUsers(
    String query, {
    Set<String> excludeIds = const {},
  }) => _remote.searchGroupUsers(query, excludeIds: excludeIds);

  @override
  Future<List<GroupInvitation>> getMyInvitations() =>
      _remote.getMyInvitations();

  @override
  Future<KhatamGroup> acceptGroupInvitation(String groupId) =>
      _remote.acceptGroupInvitation(groupId);

  @override
  Future<void> rejectGroupInvitation(String groupId) =>
      _remote.rejectGroupInvitation(groupId);

  @override
  Future<KhatamGroupAnalytics> getGroupAnalytics(String groupId) =>
      _remote.getGroupAnalytics(groupId);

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
    return result;
  }

  @override
  Future<List<KhatamGroupReadingSession>> getGroupReadingSessions(
    String groupId,
  ) => _remote.getGroupReadingSessions(groupId);
}
