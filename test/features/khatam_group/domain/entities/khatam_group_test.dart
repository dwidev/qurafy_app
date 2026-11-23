import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';

KhatamGroupMember _member({
  String id = 'm-1',
  bool isHost = false,
  bool isMe = false,
  bool hasConsent = true,
  int? progressPercent = 50,
}) => KhatamGroupMember(
  id: id,
  name: id,
  isHost: isHost,
  isMe: isMe,
  hasConsent: hasConsent,
  progressPercent: progressPercent,
);

KhatamGroup _group({
  bool isHost = false,
  List<KhatamGroupMember> members = const [],
}) => KhatamGroup(
  id: 'grp-1',
  name: 'Grup',
  mode: KhatamGroupMode.estafet,
  targetDate: DateTime(2026, 10, 6),
  memberCount: members.length,
  collectiveProgressPercent: 40,
  isHost: isHost,
  members: members,
);

void main() {
  group('KhatamGroup.viewerIsHost', () {
    test('true bila flag isHost grup true', () {
      expect(_group(isHost: true).viewerIsHost, isTrue);
    });

    // Response Detail (§3.20.3) bisa tak menyertakan `isHost` di level grup,
    // padahal roster memuat pemanggil sebagai host. Tanpa penurunan ini, host
    // akan tampak sebagai anggota biasa dan progres anggota lain ikut terblur.
    test('true bila roster memuat pemanggil sebagai host (isMe && isHost)', () {
      final group = _group(
        isHost: false,
        members: [
          _member(id: 'aku', isMe: true, isHost: true),
          _member(id: 'lain'),
        ],
      );

      expect(group.viewerIsHost, isTrue);
    });

    test('false bila pemanggil bukan host & tak ada host-diri di roster', () {
      final group = _group(
        isHost: false,
        members: [
          _member(id: 'host', isHost: true), // host, tapi bukan aku
          _member(id: 'aku', isMe: true), // aku, tapi bukan host
        ],
      );

      expect(group.viewerIsHost, isFalse);
    });

    test('false saat roster kosong & flag grup false', () {
      expect(_group().viewerIsHost, isFalse);
    });
  });

  group('KhatamGroup.isComplete', () {
    test('hanya true bila status server completed', () {
      final group = KhatamGroup(
        id: 'g',
        name: 'Grup',
        mode: KhatamGroupMode.estafet,
        targetDate: DateTime(2026, 10, 6),
        status: KhatamGroupStatus.completed,
        memberCount: 1,
        collectiveProgressPercent: 40,
      );

      // D5: grup bisa ditutup dengan porsi < 100%. Persentase bukan penentu.
      expect(group.isComplete, isTrue);
      expect(group.isReadOnly, isTrue);
    });

    test('100% tapi status active belum dianggap tuntas', () {
      final group = KhatamGroup(
        id: 'g',
        name: 'Grup',
        mode: KhatamGroupMode.estafet,
        targetDate: DateTime(2026, 10, 6),
        memberCount: 1,
        collectiveProgressPercent: 100,
      );

      expect(group.isComplete, isFalse);
      expect(group.isReadOnly, isFalse);
    });
  });
}
