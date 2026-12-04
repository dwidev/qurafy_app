import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/error/exceptions.dart';
import '../../domain/entities/group_invitation.dart';
import '../../domain/entities/group_invite.dart';
import '../../domain/entities/group_session_created_result.dart';
import '../../domain/entities/group_user.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../../domain/entities/khatam_group_archive_summary.dart';
import '../../domain/entities/khatam_relay_slot.dart';
import '../../domain/repositories/khatam_group_repository.dart';
import '../../../khatam/data/models/reading_session_model.dart';
import '../../../khatam/domain/entities/reading_session.dart';
import '../../../khatam/domain/entities/khatam_schedule_share_summary.dart';
import '../models/group_analytics_model.dart';
import '../models/group_archive_summary_model.dart';
import '../models/group_detail_model.dart';
import '../models/group_history_detail_model.dart';
import '../models/group_invitation_model.dart';
import '../models/group_invite_model.dart';
import '../models/group_model.dart';
import '../models/group_session_created_result_model.dart';
import '../models/group_user_model.dart';
import '../models/member_relay_analytics_model.dart';
import '../models/relay_slot_model.dart';
import '../models/relay_slot_page_model.dart';
import '../models/relay_slot_share_summary_model.dart';
import '../models/requests/create_group_request_model.dart';
import '../models/requests/create_group_reading_session_request_model.dart';
import '../models/requests/group_consent_request_model.dart';
import '../models/requests/join_group_request_model.dart';
import '../models/requests/update_group_request_model.dart';

/// Sumber data jarak jauh Khatam Bareng — **pure HTTP I/O**.
///
/// Membuka envelope `{code, message, data}` sesuai tipe (`data.result`? tidak —
/// langsung `raw['data']`), mengikuti pola `KhatamRemoteDataSourceImpl`.
abstract class KhatamGroupRemoteDataSource {
  Future<KhatamGroup?> getMyGroup();
  Future<KhatamGroup> createGroup(CreateGroupParams params);
  Future<GroupDetail> getGroupDetail(String groupId);
  Future<RelaySlotPage> getGroupRelaySlots(
    String groupId, {
    int page,
    int limit,
    String status,
    String? date,
    bool mine,
    String sort,
  });
  Future<KhatamGroup> startGroup(
    String groupId, {
    bool force = false,
    bool startNow = false,
  });
  Future<KhatamRelaySlot> takeRelaySlot(String groupId, String slotId);
  Future<GroupDetail> regenerateGroupRelaySlots(String groupId);
  Future<GroupInvite> getGroupInvite(String groupId);
  Future<GroupInvite> closeGroupInvite(String groupId);
  Future<GroupInvite> reopenGroupInvite(String groupId);
  Future<JoinGroupResult> joinGroup(JoinGroupParams params);
  Future<KhatamGroup> updateGroup(UpdateGroupParams params);
  Future<bool> setGroupConsent(String groupId, bool visibilityOn);
  Future<void> leaveGroup(String groupId);
  Future<void> deleteGroup(String groupId);
  Future<KhatamGroup> restoreGroup(String groupId);
  Future<List<GroupUser>> searchGroupUsers(
    String query, {
    Set<String> excludeIds,
  });
  Future<List<GroupInvitation>> getMyInvitations();
  Future<KhatamGroup> acceptGroupInvitation(String groupId);
  Future<void> rejectGroupInvitation(String groupId);
  Future<KhatamGroupAnalytics> getGroupAnalytics(
    String groupId, {
    int? month,
    int? year,
    String? weekStart,
  });
  Future<KhatamMemberRelayAnalytics> getMemberRelayAnalytics(
    String groupId,
    String userId,
  );
  Future<List<KhatamGroupArchiveSummary>> getGroupHistory();
  Future<GroupHistoryDetail> getGroupHistoryDetail(String groupId);
  Future<GroupSessionCreatedResult> createGroupReadingSession(
    CreateGroupReadingSessionParams params,
  );
  Future<List<ReadingSession>> getGroupReadingSessions(
    String groupId,
    String slotId,
  );
  Future<KhatamScheduleShareSummary> getRelaySlotShareSummary(
    String groupId,
    String slotId,
  );
}

@LazySingleton(as: KhatamGroupRemoteDataSource)
class KhatamGroupRemoteDataSourceImpl implements KhatamGroupRemoteDataSource {
  final DioClient _client;

  KhatamGroupRemoteDataSourceImpl(this._client);

  @override
  Future<KhatamGroup?> getMyGroup() async {
    try {
      final response = await _client.get(ApiEndpoints.groupsMe);
      final raw = response.data as Map<String, dynamic>;
      final data = raw['data'] as Map<String, dynamic>?;
      final groupRaw = data?['group'];
      if (groupRaw is Map<String, dynamic>) {
        return GroupModel.fromJson(groupRaw);
      }
      return null;
    } on ServerException catch (e) {
      // Belum punya grup juga dilaporkan sebagai data.group == null; 404 dari
      // backend tetap diperlakukan sama (tidak ada grup).
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<KhatamGroup> createGroup(CreateGroupParams params) async {
    final body = CreateGroupRequestModel.fromDomain(params).toJson();
    final response = await _client.post(ApiEndpoints.groups, data: body);
    final raw = response.data as Map<String, dynamic>;
    return GroupModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<GroupDetail> getGroupDetail(String groupId) async {
    final response = await _client.get(ApiEndpoints.groupDetail(groupId));
    final raw = response.data as Map<String, dynamic>;
    return GroupDetailModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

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
    final response = await _client.get(
      ApiEndpoints.groupRelaySlots(groupId),
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != 'all') 'status': status,
        'date': ?date,
        if (mine) 'mine': true,
        'sort': sort,
      },
    );
    final raw = response.data as Map<String, dynamic>;
    return RelaySlotPageModel.fromJson(raw);
  }

  @override
  Future<KhatamGroup> startGroup(
    String groupId, {
    bool force = false,
    bool startNow = false,
  }) async {
    // Body opsional; kirim hanya flag yang diminta (§3.20.5). `force` menjatuhkan
    // pending, `startNow` membuka kunci jadwal — keduanya saling bebas.
    final body = <String, dynamic>{
      if (force) 'force': true,
      if (startNow) 'startNow': true,
    };
    final response = await _client.post(
      ApiEndpoints.groupStart(groupId),
      data: body.isEmpty ? null : body,
    );
    final raw = response.data as Map<String, dynamic>;
    return GroupModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<KhatamRelaySlot> takeRelaySlot(String groupId, String slotId) async {
    final response = await _client.post(
      ApiEndpoints.groupRelaySlotTake(groupId, slotId),
    );
    final raw = response.data as Map<String, dynamic>;
    return RelaySlotModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<GroupDetail> regenerateGroupRelaySlots(String groupId) async {
    // Tanpa body (§3.20.6b). Respons `data` = objek Detail terbaru (§3.20.3).
    final response = await _client.post(
      ApiEndpoints.groupRelaySlotRegenerate(groupId),
    );
    final raw = response.data as Map<String, dynamic>;
    return GroupDetailModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<GroupInvite> getGroupInvite(String groupId) async {
    final response = await _client.get(ApiEndpoints.groupInvite(groupId));
    final raw = response.data as Map<String, dynamic>;
    return GroupInviteModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<GroupInvite> closeGroupInvite(String groupId) async {
    final response = await _client.post(ApiEndpoints.groupInviteClose(groupId));
    final raw = response.data as Map<String, dynamic>;
    return GroupInviteModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<GroupInvite> reopenGroupInvite(String groupId) async {
    final response = await _client.post(
      ApiEndpoints.groupInviteReopen(groupId),
    );
    final raw = response.data as Map<String, dynamic>;
    return GroupInviteModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<JoinGroupResult> joinGroup(JoinGroupParams params) async {
    final body = JoinGroupRequestModel.fromDomain(params).toJson();
    final response = await _client.post(ApiEndpoints.groupsJoin, data: body);
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>;
    return JoinGroupResult(
      group: GroupModel.fromJson(data['group'] as Map<String, dynamic>),
      portionsRecalculated: data['portionsRecalculated'] as bool? ?? false,
    );
  }

  @override
  Future<KhatamGroup> updateGroup(UpdateGroupParams params) async {
    final body = UpdateGroupRequestModel.fromDomain(params).toJson();
    final response = await _client.patch(
      ApiEndpoints.groupUpdate(params.groupId),
      data: body,
    );
    final raw = response.data as Map<String, dynamic>;
    return GroupModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<bool> setGroupConsent(String groupId, bool visibilityOn) async {
    final body = GroupConsentRequestModel(visibilityOn: visibilityOn).toJson();
    final response = await _client.put(
      ApiEndpoints.groupPrivacy(groupId),
      data: body,
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>?;
    return data?['visibilityOn'] as bool? ?? visibilityOn;
  }

  @override
  Future<void> leaveGroup(String groupId) async {
    await _client.delete(ApiEndpoints.groupMembership(groupId));
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    await _client.delete(
      ApiEndpoints.groupDelete(groupId),
      queryParameters: {'confirm': true},
    );
  }

  @override
  Future<KhatamGroup> restoreGroup(String groupId) async {
    final response = await _client.post(ApiEndpoints.groupRestore(groupId));
    final raw = response.data as Map<String, dynamic>;
    return GroupModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<List<GroupUser>> searchGroupUsers(
    String query, {
    Set<String> excludeIds = const {},
  }) async {
    final response = await _client.get(
      ApiEndpoints.groupsUserSearch,
      queryParameters: {
        'q': query,
        if (excludeIds.isNotEmpty) 'excludeIds': excludeIds.join(','),
      },
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as List<dynamic>? ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(GroupUserModel.fromJson)
        .toList();
  }

  @override
  Future<KhatamGroupAnalytics> getGroupAnalytics(
    String groupId, {
    int? month,
    int? year,
    String? weekStart,
  }) async {
    final response = await _client.get(
      ApiEndpoints.groupAnalytics(groupId),
      queryParameters: {
        'month': ?month,
        'year': ?year,
        'weekStart': ?weekStart,
      },
    );
    final raw = response.data as Map<String, dynamic>;
    return GroupAnalyticsModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<KhatamMemberRelayAnalytics> getMemberRelayAnalytics(
    String groupId,
    String userId,
  ) async {
    final response = await _client.get(
      ApiEndpoints.groupMemberRelayAnalytics(groupId, userId),
    );
    final raw = response.data as Map<String, dynamic>;
    return MemberRelayAnalyticsModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<List<GroupInvitation>> getMyInvitations() async {
    final response = await _client.get(ApiEndpoints.groupInvitations);
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as List<dynamic>? ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(GroupInvitationModel.fromJson)
        .toList();
  }

  @override
  Future<KhatamGroup> acceptGroupInvitation(String groupId) async {
    final response = await _client.post(
      ApiEndpoints.groupInvitationAccept(groupId),
    );
    final raw = response.data as Map<String, dynamic>;
    return GroupModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<void> rejectGroupInvitation(String groupId) async {
    await _client.post(ApiEndpoints.groupInvitationReject(groupId));
  }

  @override
  Future<List<KhatamGroupArchiveSummary>> getGroupHistory() async {
    final response = await _client.get(ApiEndpoints.groupsHistory);
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as List<dynamic>? ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(GroupArchiveSummaryModel.fromJson)
        .toList();
  }

  @override
  Future<GroupHistoryDetail> getGroupHistoryDetail(String groupId) async {
    final response = await _client.get(
      ApiEndpoints.groupHistoryDetail(groupId),
    );
    final raw = response.data as Map<String, dynamic>;
    return GroupHistoryDetailModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<GroupSessionCreatedResult> createGroupReadingSession(
    CreateGroupReadingSessionParams params,
  ) async {
    final body = CreateGroupReadingSessionRequestModel.fromDomain(params)
        .toJson();
    final response = await _client.post(
      ApiEndpoints.groupSessions(params.groupId),
      data: body,
    );
    final raw = response.data as Map<String, dynamic>;
    return GroupSessionCreatedResultModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<List<ReadingSession>> getGroupReadingSessions(
    String groupId,
    String slotId,
  ) async {
    final response = await _client.get(
      ApiEndpoints.groupRelaySlotSessions(groupId, slotId),
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>? ?? const {};
    final list = data['sessions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ReadingSessionModel.fromJson)
        .toList();
  }

  @override
  Future<KhatamScheduleShareSummary> getRelaySlotShareSummary(
    String groupId,
    String slotId,
  ) async {
    final response = await _client.get(
      ApiEndpoints.groupRelaySlotShare(groupId, slotId),
    );
    final raw = response.data as Map<String, dynamic>;
    return RelaySlotShareSummaryModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
  }
}
