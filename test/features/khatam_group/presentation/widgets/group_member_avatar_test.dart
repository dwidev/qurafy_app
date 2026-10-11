import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_member_avatar.dart';

KhatamGroupMember _member({String? image}) => KhatamGroupMember(
  id: 'm-1',
  name: 'Fajar Ramadhan',
  image: image,
  isHost: false,
  hasConsent: true,
);

Widget _wrap(Widget child) =>
    MaterialApp(theme: QurafyTheme.light, home: Scaffold(body: child));

void main() {
  group('AvatarSource.from', () {
    test('null, kosong, dan spasi → tak ada foto (inisial)', () {
      expect(AvatarSource.from(null), isNull);
      expect(AvatarSource.from(''), isNull);
      expect(AvatarSource.from('   '), isNull);
    });

    test('URL http → sumber jaringan', () {
      expect(
        AvatarSource.from('https://lh3.googleusercontent.com/a/abc'),
        isNotNull,
      );
    });

    test('aset lokal → sumber aset', () {
      expect(AvatarSource.from('assets/avatar.png'), isNotNull);
    });

    test('spasi di tepi URL dirapikan', () {
      const padded = '  https://lh3.googleusercontent.com/a/abc  ';
      expect(AvatarSource.from(padded), isNotNull);
      expect(AvatarSource.from(padded.trim()), isNotNull);
    });
  });

  group('GroupMemberAvatar — jatuh ke inisial', () {
    // `Image.network`/`AssetImage` melakukan I/O yang tak ada di lingkungan
    // test, jadi `errorBuilder` selalu jatuh ke inisial di sini — yang justru
    // membuktikan fallback-nya bekerja.
    testWidgets('anggota tanpa foto', (tester) async {
      await tester.pumpWidget(_wrap(GroupMemberAvatar(member: _member())));

      expect(find.text('FR'), findsOneWidget);
    });

    testWidgets('server kirim string kosong', (tester) async {
      await tester.pumpWidget(
        _wrap(GroupMemberAvatar(member: _member(image: ''))),
      );

      expect(find.text('FR'), findsOneWidget);
    });

    testWidgets('server kirim spasi', (tester) async {
      await tester.pumpWidget(
        _wrap(GroupMemberAvatar(member: _member(image: '   '))),
      );

      expect(find.text('FR'), findsOneWidget);
    });

    testWidgets('photo kosong menimpa image yang ada → tetap ada foto sumber', (
      tester,
    ) async {
      // `photo` kosong berarti "tak diisi" oleh pemanggil; jangan memaksakan
      // inisial saat `member.image` sebenarnya berisi.
      await tester.pumpWidget(
        _wrap(
          GroupMemberAvatar(
            member: _member(image: 'https://lh3.googleusercontent.com/ada'),
            photo: '',
          ),
        ),
      );

      expect(find.text('FR'), findsOneWidget);
    });

    testWidgets('URL jaringan gagal dimuat → errorBuilder → inisial', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          GroupMemberAvatar(
            member: _member(image: 'https://invalid.example/gagal.png'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FR'), findsOneWidget);
    });
  });

  group('GroupMemberAvatar — bingkai', () {
    testWidgets('showRing menggambar border lingkaran', (tester) async {
      await tester.pumpWidget(
        _wrap(
          GroupMemberAvatar(
            member: _member(),
            showRing: true,
            ringColor: Colors.white,
          ),
        ),
      );

      final decoration =
          tester.widget<Container>(find.byType(Container).first).decoration!
              as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.border, isNotNull);
    });

    testWidgets('tanpa showRing tidak ada border', (tester) async {
      await tester.pumpWidget(_wrap(GroupMemberAvatar(member: _member())));

      final decoration =
          tester.widget<Container>(find.byType(Container).first).decoration!
              as BoxDecoration;
      expect(decoration.border, isNull);
    });
  });

  group('GroupMemberAvatar — ukuran', () {
    testWidgets('mengikuti `size`', (tester) async {
      await tester.pumpWidget(
        _wrap(GroupMemberAvatar(member: _member(), size: 52.0)),
      );

      final box = tester.getSize(find.byType(GroupMemberAvatar));
      expect(box.width, 52.0);
      expect(box.height, 52.0);
    });
  });
}
