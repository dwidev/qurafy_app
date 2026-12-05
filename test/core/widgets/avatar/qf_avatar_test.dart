import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/widgets/avatar/qf_avatar.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

QfAvatar _avatar({
  AvatarSource? source,
  String initials = 'FR',
  bool hidden = false,
  double size = 40.0,
}) => QfAvatar(
  source: source,
  initials: initials,
  size: size,
  backgroundColor: Colors.grey.shade200,
  initialsStyle: const TextStyle(fontSize: 12.0),
  hidden: hidden,
  hiddenChild: const Icon(Icons.visibility_off, size: 14.0),
);

void main() {
  group('QfAvatar — foto vs tanpa foto', () {
    testWidgets('tanpa sumber foto → inisial, bukan gambar', (tester) async {
      await tester.pumpWidget(_wrap(_avatar()));

      expect(find.text('FR'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('sumber jaringan → gambar memakai ResizeImage fit', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(_avatar(source: AvatarSource.network('https://a.example/f.png'))),
      );

      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image as ResizeImage;
      expect(provider.imageProvider, isA<NetworkImage>());
      expect(provider.policy, ResizeImagePolicy.fit);
      expect(find.text('FR'), findsNothing);
    });

    testWidgets('sumber aset → AssetImage, bukan NetworkImage', (tester) async {
      await tester.pumpWidget(
        _wrap(_avatar(source: AvatarSource.from('assets/avatar.png'))),
      );

      final provider = tester.widget<Image>(find.byType(Image)).image;
      expect((provider as ResizeImage).imageProvider, isA<AssetImage>());
    });

    testWidgets('foto jaringan gagal → inisial, bukan kotak kosong', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          _avatar(
            source: AvatarSource.network('https://invalid.example/x.png'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FR'), findsOneWidget);
    });
  });

  group('QfAvatar — tersembunyi', () {
    testWidgets('hidden menampilkan ikon mata, bukan inisial', (tester) async {
      await tester.pumpWidget(_wrap(_avatar(hidden: true)));

      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      expect(find.text('FR'), findsNothing);
    });

    testWidgets('hidden juga menutupi foto, bukan hanya inisial', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          _avatar(
            source: AvatarSource.network('https://a.example/f.png'),
            hidden: true,
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });
}
