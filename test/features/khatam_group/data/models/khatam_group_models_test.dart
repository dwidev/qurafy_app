import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_analytics_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_archive_summary_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_detail_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_invitation_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_invite_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_member_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_session_created_result_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/group_user_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/relay_slot_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/relay_slot_page_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/verse_position_model.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_analytics.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_archive_summary.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';

/// Fixture persis dari `docs/api-contract.md` §3.20.0 — `Position`.
const Map<String, dynamic> _versePositionJson = {
  'surah': 2,
  'verse': 41,
  'surahNameId': 'Al-Baqarah',
  'surahNameArabic': 'البقرة',
  'juz': 1,
  'page': 5,
};

/// Fixture §3.20.0 — `Group`, dengan satu anggota `progressPercent: null`.
const Map<String, dynamic> _groupJson = {
  'id': 'grp-estafet-1',
  'name': 'Khatam Keluarga',
  'mode': 'estafet',
  'targetDate': '2026-10-06',
  'memberCount': 5,
  'collectiveProgressPercent': 42,
  'isArchived': false,
  'isHost': true,
  'isStarted': true,
  'members': [
    {
      'id': 'm-1',
      'name': 'Kamu',
      'isHost': true,
      'isMe': true,
      'hasConsent': true,
      'progressPercent': 46,
    },
    {
      'id': 'm-3',
      'name': 'Fajar',
      'isHost': false,
      'isMe': false,
      'hasConsent': false,
      'progressPercent': null,
    },
  ],
};

/// Fixture §3.20.0 — `RelaySlot`, dengan `start`/`end` terstruktur.
const Map<String, dynamic> _relaySlotJson = {
  'id': 'slot-3',
  'dayNumber': 2,
  'date': '2026-09-13',
  'timeRange': '05:00 – 14:00',
  'verseRange': 'Al-Baqarah 41 – 60',
  'start': _versePositionJson,
  'end': {
    'surah': 2,
    'verse': 60,
    'surahNameId': 'Al-Baqarah',
    'surahNameArabic': 'البقرة',
    'juz': 1,
    'page': 7,
  },
  'verseCount': 20,
  'status': 'taken',
  'member': {
    'id': 'u-3',
    'name': 'Kamu',
    'image': 'https://cdn.example/u-3.png',
  },
  'isOpenForRelay': false,
};

void main() {
  group('VersePositionModel.fromJson', () {
    test('memetakan seluruh field kontrak §3.20.0', () {
      final model = VersePositionModel.fromJson(_versePositionJson);

      expect(model.surah, 2);
      expect(model.verse, 41);
      expect(model.surahNameId, 'Al-Baqarah');
      expect(model.surahNameArabic, 'البقرة');
      expect(model.juz, 1);
      expect(model.page, 5);
    });

    test('tryFromJson null-safe untuk start/end yang kosong', () {
      expect(VersePositionModel.tryFromJson(null), isNull);
      expect(VersePositionModel.tryFromJson('bukan objek'), isNull);
      expect(VersePositionModel.tryFromJson(_versePositionJson), isNotNull);
    });

    test('juz & page absen/null → fallback ke 0', () {
      final model = VersePositionModel.fromJson({
        'surah': 1,
        'verse': 1,
        'surahNameId': 'Al-Fatihah',
        'surahNameArabic': 'الفاتحة',
      });
      expect(model.juz, 0);
      expect(model.page, 0);
    });
  });

  group('GroupModel.fromJson', () {
    test('memetakan Group lengkap + members', () {
      final model = GroupModel.fromJson(_groupJson);

      expect(model.id, 'grp-estafet-1');
      expect(model.name, 'Khatam Keluarga');
      expect(model.mode, KhatamGroupMode.estafet);
      expect(model.targetDate, DateTime(2026, 10, 6));
      expect(model.memberCount, 5);
      expect(model.collectiveProgressPercent, 42);
      expect(model.isArchived, isFalse);
      expect(model.isHost, isTrue);
      expect(model.isStarted, isTrue);
      expect(model.members.length, 2);
    });

    test('status dibaca dari wire; absen → active (kompatibel mundur)', () {
      final completed = GroupModel.fromJson({
        ..._groupJson,
        'status': 'completed',
      });
      expect(completed.status, KhatamGroupStatus.completed);
      expect(completed.isComplete, isTrue);

      final legacy = GroupModel.fromJson(_groupJson);
      expect(legacy.status, KhatamGroupStatus.active);
      expect(legacy.isComplete, isFalse);
    });

    test('anggota tanpa consent → progressPercent null, bukan 0 (§3.20.0)', () {
      final model = GroupModel.fromJson(_groupJson);

      final fajar = model.members.firstWhere((m) => m.id == 'm-3');
      expect(fajar.hasConsent, isFalse);
      expect(fajar.progressPercent, isNull);
      expect(fajar.visibleProgress(), isNull);

      final kamu = model.members.firstWhere((m) => m.id == 'm-1');
      expect(kamu.progressPercent, 46);
      expect(kamu.visibleProgress(), 46);
    });

    test('mode tak dikenal jatuh ke estafet', () {
      final model = GroupModel.fromJson({..._groupJson, 'mode': 'aneh'});
      expect(model.mode, KhatamGroupMode.estafet);
    });

    test('memetakan startDate & isStartLocked (§3.20.0)', () {
      final model = GroupModel.fromJson({
        ..._groupJson,
        'isStarted': false,
        'startDate': '2026-09-12',
        'isStartLocked': true,
      });

      expect(model.startDate, DateTime(2026, 9, 12));
      expect(model.isStartLocked, isTrue);
      expect(model.isStarted, isFalse);
    });

    test('startDate kosong/tak ada → null, isStartLocked bawaan false', () {
      final model = GroupModel.fromJson(_groupJson);

      expect(model.startDate, isNull);
      expect(model.isStartLocked, isFalse);
    });
  });

  group('GroupMemberModel.fromJson', () {
    test('tanpa consent + server kirim null → progressPercent null', () {
      final hidden = GroupMemberModel.fromJson({
        'id': 'm',
        'name': 'X',
        'isHost': false,
        'isMe': false,
        'hasConsent': false,
        'progressPercent': null,
      });
      expect(hidden.progressPercent, isNull);
      // Non-host: tetap "Tersembunyi".
      expect(hidden.visibleProgress(), isNull);
    });

    test('tanpa consent TAPI server kirim angka (pengecualian host) → angka '
        'disimpan apa adanya, host melihatnya', () {
      final hosted = GroupMemberModel.fromJson({
        'id': 'm',
        'name': 'X',
        'isHost': false,
        'isMe': false,
        'hasConsent': false,
        'progressPercent': 99,
      });
      // DTO tak membuang angka yang sengaja dikirim server untuk host.
      expect(hosted.progressPercent, 99);
      // Host melihat 99; anggota lain tetap "Tersembunyi".
      expect(hosted.visibleProgress(viewerIsHost: true), 99);
      expect(hosted.visibleProgress(), isNull);
    });

    test('hasConsent absen → default true (tampil per §3.20.0)', () {
      final member = GroupMemberModel.fromJson({
        'id': 'm',
        'name': 'X',
        'isHost': false,
        'isMe': false,
        'progressPercent': 30,
      });
      expect(member.hasConsent, isTrue);
      expect(member.visibleProgress(), 30);
    });

    test('membershipStatus wire dipetakan; absen → active', () {
      final active = GroupMemberModel.fromJson({
        'id': 'm',
        'name': 'X',
        'isHost': false,
        'isMe': false,
        'hasConsent': true,
      });
      expect(active.membershipStatus, GroupMemberStatus.active);
      expect(active.isPending, isFalse);

      final pending = GroupMemberModel.fromJson({
        'id': 'm',
        'name': 'X',
        'isHost': false,
        'isMe': false,
        'hasConsent': true,
        'membershipStatus': 'pending',
      });
      expect(pending.membershipStatus, GroupMemberStatus.pending);
      expect(pending.isPending, isTrue);

      final unknown = GroupMemberModel.fromJson({
        'id': 'm',
        'name': 'X',
        'isHost': false,
        'isMe': false,
        'hasConsent': true,
        'membershipStatus': 'kuno',
      });
      expect(unknown.membershipStatus, GroupMemberStatus.active);
    });
  });

  group('RelaySlotModel.fromJson', () {
    test('start/end menjadi Position terstruktur', () {
      final slot = RelaySlotModel.fromJson(_relaySlotJson);

      expect(slot.id, 'slot-3');
      expect(slot.dayNumber, 2);
      expect(slot.date, DateTime(2026, 9, 13));
      expect(slot.timeRange, '05:00 – 14:00');
      expect(slot.verseRange, 'Al-Baqarah 41 – 60');
      expect(slot.start?.surah, 2);
      expect(slot.start?.verse, 41);
      expect(slot.end?.verse, 60);
      expect(slot.verseCount, 20);
      expect(slot.status, RelayStatus.taken);
      expect(slot.holderLabel, 'Kamu');
      expect(slot.member?.id, 'u-3');
      expect(slot.member?.image, 'https://cdn.example/u-3.png');
    });

    test('start/end null → kartu jatuh ke verseRange', () {
      final slot = RelaySlotModel.fromJson({
        'id': 'slot-9',
        'dayNumber': 1,
        'date': '2026-09-12',
        'timeRange': '05:00 – 14:00',
        'verseRange': 'An-Nas 1 – 6',
        'status': 'scheduled',
        'member': null,
        'isOpenForRelay': false,
      });
      expect(slot.start, isNull);
      expect(slot.end, isNull);
      expect(slot.verseRange, 'An-Nas 1 – 6');
    });

    test('papan terbuka: isOpenForRelay true tanpa pemegang', () {
      final slot = RelaySlotModel.fromJson({
        ..._relaySlotJson,
        'member': null,
        'isOpenForRelay': true,
        'status': 'scheduled',
      });
      expect(slot.isOpenForRelay, isTrue);
      expect(slot.holderLabel, 'Belum dipegang');
    });

    test('member absen/null → null (belum dipegang)', () {
      final noMember = RelaySlotModel.fromJson({
        ..._relaySlotJson,
        'member': null,
      });
      expect(noMember.member, isNull);
      expect(noMember.holderLabel, 'Belum dipegang');

      final missing = RelaySlotModel.fromJson(
        {..._relaySlotJson}..remove('member'),
      );
      expect(missing.member, isNull);
    });

    test('member bukan objek → null, bukan error', () {
      final slot = RelaySlotModel.fromJson({
        ..._relaySlotJson,
        'member': 'bukan objek',
      });
      expect(slot.member, isNull);
    });

    test('member tanpa foto → image null (avatar jatuh ke inisial)', () {
      final slot = RelaySlotModel.fromJson({
        ..._relaySlotJson,
        'member': {'id': 'u-9', 'name': 'Fajar', 'image': null},
      });
      expect(slot.member?.id, 'u-9');
      expect(slot.member?.name, 'Fajar');
      expect(slot.member?.image, isNull);
      expect(slot.member?.initials, 'FA');
    });

    test('toJson menyertakan member hanya bila ada', () {
      final withMember = RelaySlotModel.fromJson(_relaySlotJson);
      final member = withMember.toJson()['member'] as Map<String, dynamic>;
      expect(member['id'], 'u-3');
      expect(member['name'], 'Kamu');
      expect(member['image'], 'https://cdn.example/u-3.png');

      final withoutMember = RelaySlotModel.fromJson({
        ..._relaySlotJson,
        'member': null,
      });
      expect(withoutMember.toJson().containsKey('member'), isFalse);
    });

    test('resumeFrom diisi → posisi lanjutan sesi (§3.20.0)', () {
      final slot = RelaySlotModel.fromJson({
        ..._relaySlotJson,
        'isMe': true,
        'resumeFrom': {
          'surah': 2,
          'verse': 41,
          'surahNameId': 'Al-Baqarah',
          'surahNameArabic': 'البقرة',
          'juz': 1,
          'page': 7,
        },
      });

      expect(slot.hasResume, isTrue);
      expect(slot.resumeFrom?.surah, 2);
      expect(slot.resumeFrom?.verse, 41);
      expect(slot.resumeFrom?.page, 7);
    });

    test('resumeFrom null → belum ada sesi / porsi orang lain', () {
      final slot = RelaySlotModel.fromJson(_relaySlotJson);

      expect(slot.hasResume, isFalse);
      expect(slot.resumeFrom, isNull);
    });

    test('toJson menyertakan resumeFrom hanya bila ada', () {
      final withResume = RelaySlotModel.fromJson({
        ..._relaySlotJson,
        'isMe': true,
        'resumeFrom': _versePositionJson,
      });
      expect(withResume.toJson()['resumeFrom'], isNotNull);

      final withoutResume = RelaySlotModel.fromJson(_relaySlotJson);
      expect(withoutResume.toJson().containsKey('resumeFrom'), isFalse);
    });
  });

  group('RelaySlotPageModel.fromJson — envelope paginasi §3.20.4', () {
    test('membaca array data + sibling pagination', () {
      final page = RelaySlotPageModel.fromJson({
        'code': '200',
        'message': 'success',
        'data': [_relaySlotJson],
        'pagination': {
          'page': 1,
          'limit': 20,
          'totalItems': 63,
          'totalPages': 4,
          'hasNextPage': true,
        },
      });

      expect(page.slots.length, 1);
      expect(page.slots.first.id, 'slot-3');
      expect(page.page, 1);
      expect(page.limit, 20);
      expect(page.totalItems, 63);
      expect(page.totalPages, 4);
      expect(page.hasNextPage, isTrue);
    });
  });

  group('GroupDetailModel.fromJson — §3.20.3', () {
    test('roster dari group.members bersarang + relaySlots top-level', () {
      final detail = GroupDetailModel.fromJson({
        // Roster kini bersarang di `group.members`, bukan top-level.
        'group': _groupJson,
        'relaySlots': [_relaySlotJson],
        // Detail tak lagi mengirim daftar bagian terbuka (hanya angka total).
        'openRelayCount': 7,
        'canRegenerateRelay': true,
      });

      expect(detail.group.id, 'grp-estafet-1');
      expect(detail.members.length, 2);
      expect(detail.members.first.id, 'm-1');
      expect(detail.relaySlots.length, 1);
      expect(detail.openRelayCount, 7);
      expect(detail.canRegenerateRelay, isTrue);
    });

    test('fallback ke members top-level bila group.members absen', () {
      final detail = GroupDetailModel.fromJson({
        'group': {..._groupJson}..remove('members'),
        'members': [
          {
            'id': 'm-1',
            'name': 'Kamu',
            'isHost': true,
            'isMe': true,
            'hasConsent': true,
            'progressPercent': 46,
          },
        ],
        'relaySlots': const [],
      });
      expect(detail.members.length, 1);
      expect(detail.members.first.id, 'm-1');
    });

    test('openRelayCount absen → 0, bukan crash', () {
      final detail = GroupDetailModel.fromJson({
        'group': _groupJson,
        'relaySlots': const [],
      });
      expect(detail.openRelayCount, 0);
    });

    test('canRegenerateRelay absen → false (tombol disembunyikan)', () {
      final detail = GroupDetailModel.fromJson({
        'group': _groupJson,
        'relaySlots': const [],
      });
      expect(detail.canRegenerateRelay, isFalse);
    });

    test('mySlot objek → dipetakan jadi RelaySlot', () {
      final detail = GroupDetailModel.fromJson({
        'group': _groupJson,
        'relaySlots': const [],
        'mySlot': _relaySlotJson,
      });

      expect(detail.mySlot, isNotNull);
      expect(detail.mySlot!.id, 'slot-3');
    });

    test('mySlot null / absen → null, bukan objek karangan', () {
      final withNull = GroupDetailModel.fromJson({
        'group': _groupJson,
        'relaySlots': const [],
        'mySlot': null,
      });
      final absent = GroupDetailModel.fromJson({
        'group': _groupJson,
        'relaySlots': const [],
      });

      expect(withNull.mySlot, isNull);
      expect(absent.mySlot, isNull);
    });

    test(
      'mySlots array → dipetakan berurutan, sumber tumpukan "Giliranku"',
      () {
        final detail = GroupDetailModel.fromJson({
          'group': _groupJson,
          'relaySlots': const [],
          'mySlots': [
            _relaySlotJson,
            {..._relaySlotJson, 'id': 'slot-4'},
          ],
        });

        expect(detail.mySlots.length, 2);
        expect(detail.mySlots.first.id, 'slot-3');
        expect(detail.mySlots.last.id, 'slot-4');
      },
    );

    test('mySlots absen → daftar kosong, bukan crash', () {
      final detail = GroupDetailModel.fromJson({
        'group': _groupJson,
        'relaySlots': const [],
      });
      expect(detail.mySlots, isEmpty);
    });
  });

  group('GroupInviteModel.fromJson — §3.20.7', () {
    test('memetakan kode, tautan, status & waktu', () {
      final invite = GroupInviteModel.fromJson({
        'code': 'QRF-8K2M',
        'inviteLink': 'https://qurafy.site/join/QRF-8K2M',
        'isClosed': true,
        'closedAt': '2026-09-10T12:00:00Z',
        'validUntil': '2026-09-20T00:00:00Z',
        'isActive': false,
      });

      expect(invite.code, 'QRF-8K2M');
      expect(invite.inviteLink, 'https://qurafy.site/join/QRF-8K2M');
      expect(invite.isClosed, isTrue);
      expect(invite.closedAt, isNotNull);
      expect(invite.validUntil, isNotNull);
      expect(invite.isActive, isFalse);
    });

    test('isActive dipetakan apa adanya dari server', () {
      final invite = GroupInviteModel.fromJson({
        'code': 'QRF-0001',
        'inviteLink': 'https://qurafy.site/join/QRF-0001',
        'isClosed': false,
        'isActive': true,
      });

      // Grup masih menerima anggota walau belum ditutup — otoritas server.
      expect(invite.isActive, isTrue);
    });

    test('isActive absen → turun dari isClosed (tak menyalakan share)', () {
      final closed = GroupInviteModel.fromJson({
        'code': 'QRF-0002',
        'inviteLink': 'https://qurafy.site/join/QRF-0002',
        'isClosed': true,
      });
      expect(closed.isActive, isFalse);

      final open = GroupInviteModel.fromJson({
        'code': 'QRF-0003',
        'inviteLink': 'https://qurafy.site/join/QRF-0003',
        'isClosed': false,
      });
      expect(open.isActive, isTrue);
    });

    test('closedAt/validUntil null → null, bukan error', () {
      final invite = GroupInviteModel.fromJson({
        'code': 'QRF-0000',
        'inviteLink': 'https://qurafy.site/join/QRF-0000',
        'isClosed': false,
      });
      expect(invite.closedAt, isNull);
      expect(invite.validUntil, isNull);
    });
  });

  group('GroupInvitationModel.fromJson — §3.20.19', () {
    test('memetakan seluruh field undangan pending', () {
      final invitation = GroupInvitationModel.fromJson({
        'groupId': 'grp-estafet-1',
        'groupName': 'Khatam Keluarga',
        'mode': 'estafet',
        'targetDate': '2026-10-06',
        'hostId': 'u-host',
        'hostName': 'Fahmi',
        'invitedAt': '2026-09-12T08:00:00Z',
        'expiresAt': '2026-09-19T08:00:00Z',
      });

      expect(invitation.groupId, 'grp-estafet-1');
      expect(invitation.groupName, 'Khatam Keluarga');
      expect(invitation.mode, KhatamGroupMode.estafet);
      expect(invitation.targetDate, DateTime(2026, 10, 6));
      expect(invitation.hostId, 'u-host');
      expect(invitation.hostName, 'Fahmi');
      expect(invitation.invitedAt.isBefore(invitation.expiresAt), isTrue);
    });

    test('field absen → fallback aman, bukan crash', () {
      final invitation = GroupInvitationModel.fromJson(const {});

      expect(invitation.groupId, '');
      expect(invitation.groupName, '');
      expect(invitation.mode, KhatamGroupMode.estafet);
      expect(invitation.hostName, '');
    });

    test('mode tak dikenal jatuh ke estafet', () {
      final invitation = GroupInvitationModel.fromJson({
        'groupId': 'g',
        'groupName': 'G',
        'mode': 'aneh',
      });
      expect(invitation.mode, KhatamGroupMode.estafet);
    });
  });

  group('GroupUserModel.fromJson — §3.20.13', () {
    test('memetakan id & nama', () {
      final user = GroupUserModel.fromJson({'id': 'u-1', 'name': 'Aisyah'});
      expect(user.id, 'u-1');
      expect(user.name, 'Aisyah');
    });

    test('membawa image kandidat bila ada', () {
      final user = GroupUserModel.fromJson({
        'id': 'u-1',
        'name': 'Aisyah',
        'image': 'https://lh3.googleusercontent.com/a/abc',
      });

      expect(user.image, 'https://lh3.googleusercontent.com/a/abc');
    });

    test('image null/absen → null (avatar inisial), bukan string kosong', () {
      final explicitNull = GroupUserModel.fromJson({
        'id': 'u-1',
        'name': 'Aisyah',
        'image': null,
      });
      final absent = GroupUserModel.fromJson({'id': 'u-2', 'name': 'Budi'});

      expect(explicitNull.image, isNull);
      expect(absent.image, isNull);
    });
  });

  group('GroupMemberModel image — §3.20.0', () {
    test('membawa image anggota', () {
      final member = GroupMemberModel.fromJson({
        'id': 'm-1',
        'name': 'Kamu',
        'image': 'https://lh3.googleusercontent.com/a/abc',
        'isHost': true,
        'isMe': true,
        'hasConsent': true,
        'progressPercent': 46,
      });

      expect(member.image, 'https://lh3.googleusercontent.com/a/abc');
    });

    test('image null → null, bukan menutupi anggota lain', () {
      final member = GroupMemberModel.fromJson({
        'id': 'm-3',
        'name': 'Fajar',
        'image': null,
        'isHost': false,
        'isMe': false,
        'hasConsent': true,
        'progressPercent': 30,
      });

      expect(member.image, isNull);
    });

    test('round-trip toJson membawa image', () {
      const member = GroupMemberModel(
        id: 'm-1',
        name: 'Kamu',
        image: 'https://lh3.googleusercontent.com/a/abc',
        isHost: true,
        isMe: true,
        hasConsent: true,
      );

      expect(
        member.toJson()['image'],
        'https://lh3.googleusercontent.com/a/abc',
      );
    });

    test('Group membawa image tiap anggotanya lewat toJson', () {
      final group = GroupModel.fromJson(_groupJson).toJson();
      final members = (group['members'] as List).cast<Map<String, dynamic>>();

      // Fixture §3.20.0 tak punya `image`; kuncinya tetap ada sebagai null.
      expect(members.every((m) => m.containsKey('image')), isTrue);
      expect(members.every((m) => m['image'] == null), isTrue);
    });
  });

  group('GroupArchiveSummaryModel.fromJson — §3.20.15', () {
    test('memetakan status wire ke enum', () {
      final summary = GroupArchiveSummaryModel.fromJson({
        'group': _groupJson,
        'status': 'completed',
        'portionsDone': 30,
        'portionsTotal': 30,
        'memberCount': 4,
      });

      expect(summary.status, KhatamGroupArchiveStatus.completed);
      expect(summary.portionsDone, 30);
      expect(summary.portionsTotal, 30);
      expect(summary.memberCount, 4);
      expect(summary.isComplete, isTrue);
      expect(summary.statusLabel, 'Tuntas');
    });

    test('completed tapi porsi kurang → label "Berakhir" (D6)', () {
      final summary = GroupArchiveSummaryModel.fromJson({
        'group': _groupJson,
        'status': 'completed',
        'portionsDone': 24,
        'portionsTotal': 30,
        'memberCount': 4,
      });

      expect(summary.isComplete, isFalse);
      expect(summary.statusLabel, 'Berakhir');
    });

    test('status tak dikenal jatuh ke active', () {
      final summary = GroupArchiveSummaryModel.fromJson({
        'group': _groupJson,
        'status': 'kuno',
        'portionsDone': 0,
        'portionsTotal': 0,
        'memberCount': 0,
      });
      expect(summary.status, KhatamGroupArchiveStatus.active);
    });
  });

  group('GroupAnalyticsModel.fromJson — §3.20.14', () {
    test('memetakan seluruh blok analitik + consent terpaksa aman', () {
      final analytics = GroupAnalyticsModel.fromJson({
        'progress': [
          {'date': '2026-09-01', 'percent': 10},
          {'date': '2026-09-02', 'percent': 42},
        ],
        'slots': {
          'done': 3,
          'taken': 1,
          'scheduled': 2,
          'missed': 0,
          'open': 1,
        },
        'contributions': [
          {
            'member': {
              'id': 'm-1',
              'name': 'Kamu',
              'isHost': true,
              'isMe': true,
              'hasConsent': true,
              'progressPercent': 46,
            },
            'portionsDone': 3,
            'portionsTaken': 4,
          },
        ],
        'memberDetails': [
          {
            'member': {
              'id': 'm-1',
              'name': 'Kamu',
              'isHost': true,
              'isMe': true,
              'hasConsent': true,
              'progressPercent': 46,
            },
            'readings': [
              {
                'id': 'r-1',
                'verseRange': 'Al-Baqarah 41 – 60',
                'start': _versePositionJson,
                'end': {
                  'surah': 2,
                  'verse': 60,
                  'surahNameId': 'Al-Baqarah',
                  'surahNameArabic': 'البقرة',
                  'juz': 1,
                  'page': 7,
                },
                'verseCount': 20,
                'status': 'done',
                'date': '2026-09-13',
                'timeRange': '05:00 – 14:00',
              },
            ],
            'portionsDone': 3,
            'portionsTaken': 4,
            'versesRead': 20,
          },
          {
            'member': {
              'id': 'm-3',
              'name': 'Fajar',
              'isHost': false,
              'isMe': false,
              'hasConsent': false,
              'progressPercent': null,
            },
            // Server sengaja mengirim bacaan untuk anggota ini (mis. karena
            // pemanggil adalah host) — model memercayakan apa adanya, tak
            // memaksa-nol. Penyaringan anggota tersembunyi adalah wewenang
            // server (`docs/features/khatam-group.md` §4).
            'readings': [
              {
                'id': 'bocor',
                'verseRange': 'rahasia',
                'status': 'done',
                'date': '2026-09-13',
              },
            ],
            'portionsDone': 5,
            'portionsTaken': 5,
            'versesRead': 5,
          },
        ],
        'currentStreak': 2,
        'longestStreak': 5,
        'averagePortionsPerDay': 1.5,
        'rangeStart': '2026-09-01',
        'rangeEnd': '2026-09-14',
        // Kalau server mengirim aktivitas mingguan, model memakai apa adanya —
        // bentuk `WeeklyActivityGroup` (§3.20.14), bukan seed dummy.
        'weeklyActivity': {
          'weekRange': '7 – 13 Sep',
          'totalDuration': {'seconds': 2040, 'minutes': 34, 'hours': 0.6},
          'bars': [
            {
              'day': 'Sen',
              'date': '2026-09-07',
              'duration': {'seconds': 2040, 'minutes': 34, 'hours': 0.6},
              'isToday': false,
            },
          ],
        },
      });

      expect(analytics.progress.length, 2);
      expect(analytics.latestPercent, 42);
      expect(analytics.deltaPercent, 32);
      expect(analytics.slots.total, 7);
      expect(analytics.currentStreak, 2);
      expect(analytics.averagePortionsPerDay, 1.5);
      expect(analytics.rangeStart, DateTime(2026, 9, 1));

      // Klien memercayakan isi dari server (host dikecualikan di sisi server):
      // angka & bacaan yang dikirim TIDAK dipaksa-nol lagi oleh klien.
      final hidden = analytics.memberDetails.firstWhere(
        (d) => d.member.id == 'm-3',
      );
      expect(hidden.readings, isNotEmpty);
      expect(hidden.portionsDone, 5);
      expect(hidden.versesRead, 5);
      // Non-host tetap melihatnya "Tersembunyi"; host tidak.
      expect(hidden.isHidden(), isTrue);
      expect(hidden.isHidden(viewerIsHost: true), isFalse);

      // surahsTouched dari bacaan yang tuntas.
      expect(analytics.surahsTouched, [2]);
      // Mencakup ayat anggota tersembunyi yang kini diteruskan apa adanya
      // (20 dari m-1 + 5 dari m-3) — klien tak lagi memaksa-nol.
      expect(analytics.totalVersesRead, 25);

      // Aktivitas mingguan dari server dipakai apa adanya (bukan seed dummy).
      expect(analytics.weeklyActivity, isNotNull);
      expect(analytics.weeklyActivity!.weekRange, '7 – 13 Sep');
      expect(analytics.weeklyActivity!.totalDuration.minutes, 34);
      expect(analytics.weeklyActivity!.bars, hasLength(1));
      expect(analytics.weeklyActivity!.bars.single.duration.minutes, 34);
    });

    test('weeklyActivity absen → null (bukan seed dummy)', () {
      final analytics = GroupAnalyticsModel.fromJson({
        'progress': const [],
        'slots': <String, dynamic>{},
        'contributions': const [],
        'memberDetails': const [],
        'currentStreak': 0,
        'longestStreak': 0,
        'averagePortionsPerDay': 0,
        'rangeStart': '2026-09-01',
        'rangeEnd': '2026-09-14',
      });

      expect(analytics.weeklyActivity, isNull);
    });

    test('calendar §3.20.14 → GroupCalendar + CalendarDay dipetakan', () {
      final analytics = GroupAnalyticsModel.fromJson({
        'progress': const [],
        'slots': <String, dynamic>{},
        'contributions': const [],
        'memberDetails': const [],
        'currentStreak': 0,
        'longestStreak': 0,
        'averagePortionsPerDay': 0,
        'rangeStart': '2026-10-01',
        'rangeEnd': '2026-10-31',
        'calendar': {
          'month': 10,
          'year': 2026,
          'monthLabel': 'Oktober 2026',
          'totalDuration': {'seconds': 50400, 'minutes': 840, 'hours': 14},
          'activeDays': 6,
          'calendar': [
            {
              'date': '2026-10-01',
              'dayNumber': 1,
              'status': 'completed',
              'duration': {'seconds': 1800, 'minutes': 30, 'hours': 0.5},
            },
            {
              'date': '2026-10-02',
              'dayNumber': 2,
              'status': 'missed',
              'duration': {'seconds': 0, 'minutes': 0, 'hours': 0},
            },
            {
              'date': '2026-10-03',
              'dayNumber': 3,
              'status': 'upcoming',
              'duration': {'seconds': 0, 'minutes': 0, 'hours': 0},
            },
          ],
        },
      });

      final calendar = analytics.calendar;
      expect(calendar, isNotNull);
      expect(calendar!.month, 10);
      expect(calendar.year, 2026);
      expect(calendar.monthLabel, 'Oktober 2026');
      expect(calendar.totalDuration.minutes, 840);
      expect(calendar.activeDays, 6);

      expect(calendar.days.length, 3);
      final first = calendar.days.first;
      expect(first.date, DateTime(2026, 10, 1));
      expect(first.dayNumber, 1);
      expect(first.status, KhatamCalendarDayStatus.completed);
      expect(first.duration.minutes, 30);
      expect(first.isActive, isTrue);

      final second = calendar.days[1];
      expect(second.status, KhatamCalendarDayStatus.missed);
      expect(second.isActive, isFalse);

      // Nilai `status` tak dikenal → aman jatuh ke `upcoming`.
      expect(calendar.days[2].status, KhatamCalendarDayStatus.upcoming);
    });

    test('calendar absen (server lama) → null, fallback aman', () {
      final analytics = GroupAnalyticsModel.fromJson({
        'progress': const [],
        'slots': <String, dynamic>{},
        'contributions': const [],
        'memberDetails': const [],
        'currentStreak': 0,
        'longestStreak': 0,
        'averagePortionsPerDay': 0,
        'rangeStart': '2026-10-01',
        'rangeEnd': '2026-10-31',
      });

      expect(analytics.calendar, isNull);
    });

    test('prayerDistribution §3.20.14 → detik + total + primeTimeWindow', () {
      final analytics = GroupAnalyticsModel.fromJson({
        'progress': const [],
        'slots': <String, dynamic>{},
        'contributions': const [],
        'memberDetails': const [],
        'currentStreak': 0,
        'longestStreak': 0,
        'averagePortionsPerDay': 0,
        'rangeStart': '2026-10-01',
        'rangeEnd': '2026-10-31',
        'prayerDistribution': {
          'subuh': 840,
          'dhuha': 120,
          'dzuhur': 360,
          'ashar': 300,
          'maghrib': 480,
          'isya': 720,
          'night': 180,
          'total': {'seconds': 3000, 'minutes': 50, 'hours': 0.8},
          'primeTimeWindow': 'subuh',
        },
      });

      final d = analytics.prayerDistribution;
      expect(d.subuh, 840);
      expect(d.totalSeconds, 3000);
      // `total.minutes` dari server dipakai apa adanya (sumber tampilan menit).
      expect(d.total.minutes, 50);
      expect(d.primeTimeWindow, 'subuh');
      expect(d.totalSeconds, 3000);
      expect(d.primeTimeLabel, 'Subuh');
      expect(d.isEmpty, isFalse);
    });

    test('prayerDistribution total kosong → fallback nol (toleran)', () {
      final analytics = GroupAnalyticsModel.fromJson({
        'progress': const [],
        'slots': <String, dynamic>{},
        'contributions': const [],
        'memberDetails': const [],
        'currentStreak': 0,
        'longestStreak': 0,
        'averagePortionsPerDay': 0,
        'rangeStart': '2026-10-01',
        'rangeEnd': '2026-10-31',
        'prayerDistribution': {
          // 202 detik pada ashar, tetapi field `total` absen → jatuh ke 0.
          'ashar': 202,
        },
      });

      // Payload tanpa `total`: parser toleran jatuh ke nol (bukan error).
      expect(analytics.prayerDistribution.total.minutes, 0);
      expect(analytics.prayerDistribution.totalSeconds, 0);
      expect(analytics.prayerDistribution.isEmpty, isTrue);
    });

    test('prayerDistribution total detik kecil → menit dari server dipakai apa adanya', () {
      final analytics = GroupAnalyticsModel.fromJson({
        'progress': const [],
        'slots': <String, dynamic>{},
        'contributions': const [],
        'memberDetails': const [],
        'currentStreak': 0,
        'longestStreak': 0,
        'averagePortionsPerDay': 0,
        'rangeStart': '2026-10-01',
        'rangeEnd': '2026-10-31',
        'prayerDistribution': {
          'ashar': 20,
          'total': {'seconds': 20, 'minutes': 1, 'hours': 0},
        },
      });

      expect(analytics.prayerDistribution.total.minutes, 1);
    });

    test(
      'prayerDistribution primeTimeWindow label penuh → tampil apa adanya',
      () {
        final analytics = GroupAnalyticsModel.fromJson({
          'progress': const [],
          'slots': <String, dynamic>{},
          'contributions': const [],
          'memberDetails': const [],
          'currentStreak': 0,
          'longestStreak': 0,
          'averagePortionsPerDay': 0,
          'rangeStart': '2026-10-01',
          'rangeEnd': '2026-10-31',
          'prayerDistribution': {
            'subuh': 0,
            'dhuha': 1729,
            'dzuhur': 531,
            'ashar': 699,
            'maghrib': 164,
            'isya': 63,
            'night': 0,
            'primeTimeWindow': 'Dhuha / Pagi',
            'total': {'seconds': 3186, 'minutes': 53, 'hours': 0.9},
          },
        });

        final d = analytics.prayerDistribution;
        expect(d.totalSeconds, 3186);
        expect(d.primeTimeWindow, 'Dhuha / Pagi');
        // Label penuh dari server dipakai langsung (bukan "Belum cukup sesi").
        expect(d.primeTimeLabel, 'Dhuha / Pagi');
        expect(d.isEmpty, isFalse);
      },
    );

    test('prayerDistribution absen → semua nol (belum ada sesi)', () {
      final analytics = GroupAnalyticsModel.fromJson({
        'progress': const [],
        'slots': <String, dynamic>{},
        'contributions': const [],
        'memberDetails': const [],
        'currentStreak': 0,
        'longestStreak': 0,
        'averagePortionsPerDay': 0,
        'rangeStart': '2026-10-01',
        'rangeEnd': '2026-10-31',
      });

      expect(analytics.prayerDistribution.isEmpty, isTrue);
      expect(analytics.prayerDistribution.totalSeconds, 0);
    });
  });

  group('GroupSessionCreatedResultModel.fromJson — §3.20.20', () {
    const sessionJson = {
      'id': 'uuid-sesi',
      'groupId': 'grp-1',
      'slotId': 'slot-3',
      'start': _versePositionJson,
      'end': _versePositionJson,
      'startedAt': '2026-09-12T08:00:00Z',
      'endedAt': '2026-09-12T08:10:00Z',
      'durationSeconds': 600,
    };

    test(
      'membaca session, slot, kolektif, & progres pribadi (myProgressPercent)',
      () {
        final model = GroupSessionCreatedResultModel.fromJson({
          'session': sessionJson,
          'slot': _relaySlotJson,
          'collectiveProgressPercent': 42,
          'myProgressPercent': 46,
        });

        expect(model.session.id, 'uuid-sesi');
        expect(model.session.slotId, 'slot-3');
        expect(model.slot.id, 'slot-3');
        expect(model.collectiveProgressPercent, 42);
        expect(model.myProgressPercent, 46);
      },
    );

    test('myProgressPercent absen (server lama) → null, kompatibel mundur', () {
      final model = GroupSessionCreatedResultModel.fromJson({
        'session': sessionJson,
        'slot': _relaySlotJson,
        'collectiveProgressPercent': 42,
      });

      expect(model.collectiveProgressPercent, 42);
      expect(model.myProgressPercent, isNull);
    });
  });
}
