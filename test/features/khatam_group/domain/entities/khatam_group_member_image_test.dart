import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';

const _base = KhatamGroupMember(
  id: 'm-1',
  name: 'Fajar',
  isHost: false,
  hasConsent: true,
);

void main() {
  group('KhatamGroupMember.copyWith — image', () {
    test('tanpa argumen image → foto lama dipertahankan', () {
      final withPhoto = _base.copyWith(image: () => 'url-lama');

      final next = withPhoto.copyWith(
        membershipStatus: GroupMemberStatus.pending,
      );

      expect(next.image, 'url-lama');
      expect(next.membershipStatus, GroupMemberStatus.pending);
    });

    test('image diisi nilai baru → menang', () {
      final withPhoto = _base.copyWith(image: () => 'url-lama');

      final next = withPhoto.copyWith(image: () => 'url-baru');

      expect(next.image, 'url-baru');
    });

    test('image diisi null → foto dicabut', () {
      final withPhoto = _base.copyWith(image: () => 'url-lama');

      final next = withPhoto.copyWith(image: () => null);

      expect(next.image, isNull);
    });

    test('image diisi menang atas clearImage (server kirim nilai baru)', () {
      final withPhoto = _base.copyWith(image: () => 'url-lama');

      // Kasus nyata: reconcile pending selalu mengirim clearImage:true sekaligus
      // image dari payload server. Bila clearImage menang, foto baru terbuang.
      final next = withPhoto.copyWith(
        image: () => 'url-dari-server',
        clearImage: true,
      );

      expect(next.image, 'url-dari-server');
    });

    test('clearImage tanpa image → foto dikosongkan', () {
      final withPhoto = _base.copyWith(image: () => 'url-lama');

      final next = withPhoto.copyWith(clearImage: true);

      expect(next.image, isNull);
    });

    test('clearImage pada anggota tanpa foto → tetap null', () {
      final next = _base.copyWith(clearImage: true);

      expect(next.image, isNull);
    });
  });

  group('KhatamGroupMember equality', () {
    test('foto ikut menentukan kesetaraan', () {
      final a = _base.copyWith(image: () => 'url-a');
      final b = _base.copyWith(image: () => 'url-b');

      expect(a, isNot(equals(b)));
      expect(a, equals(_base.copyWith(image: () => 'url-a')));
    });
  });
}
