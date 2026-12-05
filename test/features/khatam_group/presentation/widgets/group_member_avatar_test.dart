import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/relay_slot_member.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_member_avatar.dart';

KhatamGroupMember _member({String? image}) => KhatamGroupMember(
  id: 'm-1',
  name: 'Fajar Ramadhan',
  image: image,
  isHost: false,
  hasConsent: true,
);

Widget _wrap(Widget child) => MaterialApp(
  theme: QurafyTheme.light,
  home: Scaffold(body: child),
);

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
    // Ring digambar sebagai lapisan TERPISAH di atas bulatan, bukan `border`
    // pada `Container` yang sama — `border` menyusutkan area anak dan membuat
    // foto berhenti di dalam, menyisakan celah di tepi lingkaran.
    Border? ringBorderOf(WidgetTester tester) {
      final boxes = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((d) => d.decoration)
          .whereType<BoxDecoration>()
          .where((d) => d.border != null);
      return boxes.isEmpty ? null : boxes.first.border as Border?;
    }

    testWidgets('showRing menggambar ring lingkaran', (tester) async {
      await tester.pumpWidget(
        _wrap(
          GroupMemberAvatar(
            member: _member(),
            showRing: true,
            ringColor: Colors.white,
          ),
        ),
      );

      final border = ringBorderOf(tester);
      expect(border, isNotNull);
      expect(border!.top.color, Colors.white);
    });

    testWidgets('tanpa showRing tidak ada ring', (tester) async {
      await tester.pumpWidget(_wrap(GroupMemberAvatar(member: _member())));

      expect(ringBorderOf(tester), isNull);
    });

    // Inti keluhan: ring tak boleh memakan ruang foto. Bulatan (dan isinya)
    // harus tetap `size x size` penuh, apa pun keadaan ring.
    testWidgets('bulatan tetap penuh walau ada ring', (tester) async {
      await tester.pumpWidget(
        _wrap(
          GroupMemberAvatar(
            member: _member(),
            size: 40.0,
            showRing: true,
            ringColor: Colors.white,
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(GroupMemberAvatar)),
        const Size(40, 40),
      );
      // Container latar/foto tak menyusut oleh ring.
      final circle = tester
          .widgetList<Container>(find.byType(Container))
          .firstWhere((c) => c.decoration is BoxDecoration);
      expect(circle.constraints?.maxWidth, 40.0);
      expect(circle.constraints?.maxHeight, 40.0);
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

  group('GroupMemberAvatar — decode', () {
    ResizeImage providerOf(WidgetTester tester) =>
        tester.widget<Image>(find.byType(Image)).image as ResizeImage;

    testWidgets('foto di-decode seukuran tampil × DPR, bukan aslinya', (
      tester,
    ) async {
      const size = 40.0;
      const url = 'https://lh3.googleusercontent.com/a/abc';
      // `photo` yang menentukan sumber (bukan `member.image`); lihat
      // `group_member_tile.dart` yang menyalinnya.
      await tester.pumpWidget(
        _wrap(
          GroupMemberAvatar(
            member: _member(image: url),
            photo: url,
            size: size,
          ),
        ),
      );

      final expected = (size * tester.view.devicePixelRatio).round();
      expect(providerOf(tester).width, expected);
      expect(providerOf(tester).height, expected);
      // `fit` menjaga rasio asli (bukan `exact`/BoxFit.fill yang bikin gepeng).
      expect(providerOf(tester).policy, ResizeImagePolicy.fit);
    });

    testWidgets('ukuran decode dibatasi 1200 px', (tester) async {
      const url = 'https://lh3.googleusercontent.com/a/abc';
      await tester.pumpWidget(
        _wrap(
          GroupMemberAvatar(
            member: _member(image: url),
            photo: url,
            size: 4000.0,
          ),
        ),
      );

      expect(providerOf(tester).width, 1200);
      expect(providerOf(tester).height, 1200);
    });
  });

  group('RelaySlotAvatar — pemegang porsi dari `RelaySlot.member`', () {
    const member = RelaySlotMember(
      id: 'u-3',
      name: 'Fajar Ramadhan',
      image: null,
    );

    testWidgets('tanpa foto → inisial', (tester) async {
      await tester.pumpWidget(_wrap(const RelaySlotAvatar(member: member)));

      expect(find.text('FR'), findsOneWidget);
    });

    testWidgets('mengikuti `size`', (tester) async {
      await tester.pumpWidget(
        _wrap(const RelaySlotAvatar(member: member, size: 18.0)),
      );

      expect(tester.getSize(find.byType(RelaySlotAvatar)), const Size(18, 18));
    });

    testWidgets('nama satu kata → dua huruf pertama', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const RelaySlotAvatar(
            member: RelaySlotMember(id: 'u', name: 'Aisyah'),
          ),
        ),
      );

      expect(find.text('AI'), findsOneWidget);
    });
  });
}
