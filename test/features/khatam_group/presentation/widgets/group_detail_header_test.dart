import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/detail/group_detail_header.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_member_avatar.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  final sampleGroup = KhatamGroup(
    id: 'grp-test',
    name: 'Khatam Ramadhan',
    mode: KhatamGroupMode.estafet,
    targetDate: DateTime(2026, 12, 20),
    memberCount: 5,
    collectiveProgressPercent: 42,
    isStarted: true,
    isHost: true,
  );

  final List<KhatamGroupMember> sampleMembers = [
    const KhatamGroupMember(
      id: 'm-1',
      name: 'Ahmad',
      isHost: true,
      hasConsent: true,
      progressPercent: 50,
    ),
    const KhatamGroupMember(
      id: 'm-2',
      name: 'Budi',
      isHost: false,
      hasConsent: true,
      progressPercent: 30,
    ),
  ];

  Widget buildSubject({
    ScrollController? controller,
    Widget? headerLeading,
    VoidCallback? onSettings,
    ThemeData? theme,
    bool isDark = false,
  }) {
    return localizedTestApp(
      Scaffold(
        body: CustomScrollView(
          controller: controller,
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: GroupDetailHeaderDelegate(
                group: sampleGroup,
                members: sampleMembers,
                statusBarHeight: 24.0,
                headerLeading: headerLeading,
                onSettings: onSettings ?? () {},
                isDark: isDark,
              ),
            ),
            SliverToBoxAdapter(
              child: Container(height: 1200.0, color: Colors.white),
            ),
          ],
        ),
      ),
      theme: theme ?? QurafyTheme.light,
    );
  }

  /// Membaca warna latar header langsung dari dekorasi `Container` di dalamnya.
  ///
  /// Dipakai test pergantian tema: warna inilah yang dulu "nyangkut" memakai
  /// token tema lama sesaat setelah tema diganti.
  Color? headerBackgroundColor(WidgetTester tester) {
    final containers = tester.widgetList<Container>(
      find.descendant(
        of: find.byType(SliverPersistentHeader),
        matching: find.byType(Container),
      ),
    );
    for (final container in containers) {
      final decoration = container.decoration;
      if (decoration is BoxDecoration && decoration.color != null) {
        return decoration.color;
      }
    }
    return null;
  }

  testWidgets(
    'saat expanded: menampilkan nama grup, mode target, avatar anggota, dan tombol pengaturan',
    (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Khatam Ramadhan'), findsOneWidget);
      expect(find.textContaining('Estafet'), findsOneWidget);
      expect(find.textContaining('5 anggota'), findsOneWidget);
      expect(find.byIcon(LucideIcons.settings2), findsOneWidget);
    },
  );

  testWidgets(
    'saat scroll ke bawah: menyusut ke pinned app bar dengan judul ringkas tanpa render overflow',
    (tester) async {
      final controller = ScrollController();
      await tester.pumpWidget(buildSubject(controller: controller));
      await tester.pumpAndSettle();

      // Scroll 300px ke bawah (melewati maxExtent sehingga header menciut)
      controller.jumpTo(300.0);
      await tester.pumpAndSettle();

      // Tidak ada error overflow
      expect(tester.takeException(), isNull);

      // Judul grup dan tombol pengaturan tetap terpin
      expect(find.text('Khatam Ramadhan'), findsOneWidget);
      expect(find.byIcon(LucideIcons.settings2), findsOneWidget);
      expect(
        find.textContaining('Estafet · target 20 Des 2026'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'saat scroll ke bawah: avatar anggota tetap tampil (tanpa opacity fade) dan berpindah naik ke app bar',
    (tester) async {
      final controller = ScrollController();
      await tester.pumpWidget(buildSubject(controller: controller));
      await tester.pumpAndSettle();

      final firstAvatarFinder = find.byType(GroupMemberAvatar).first;
      expect(firstAvatarFinder, findsOneWidget);
      final expandedAvatarPos = tester.getTopLeft(firstAvatarFinder);

      // Scroll 300px ke bawah (header terpin/collapsed)
      controller.jumpTo(300.0);
      await tester.pumpAndSettle();

      // Avatar tetap ada di render tree (bukan dihilangkan dengan opacity/if)
      expect(firstAvatarFinder, findsOneWidget);
      final collapsedAvatarPos = tester.getTopLeft(firstAvatarFinder);

      // Posisi Y avatar naik (nilai dy lebih kecil daripada saat expanded)
      expect(collapsedAvatarPos.dy, lessThan(expandedAvatarPos.dy));

      // Posisi X avatar bergeser ke kanan mendekati tombol pengaturan
      expect(collapsedAvatarPos.dx, greaterThan(expandedAvatarPos.dx));
    },
  );

  testWidgets(
    'label "X anggota" tidak menabrak avatar/badge saat tumpukan lebar',
    (tester) async {
      // memberCount 5 dengan 2 anggota tampak → tumpukan + badge "+3".
      // Dulu label diletakkan pada offset tetap (left + 68) sehingga ketutupan
      // avatar/badge; kini keduanya satu Row yang saling mengukur.
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final labelFinder = find.textContaining('5 anggota');
      expect(labelFinder, findsOneWidget);

      // Tepi kanan seluruh avatar + badge "+N".
      final avatars = find.byType(GroupMemberAvatar);
      final badge = find.byType(GroupMoreBadge);
      final stackRight = [
        for (var i = 0; i < tester.widgetList(avatars).length; i++)
          tester.getTopRight(avatars.at(i)).dx,
        if (badge.evaluate().isNotEmpty) tester.getTopRight(badge).dx,
      ].reduce((a, b) => a > b ? a : b);

      // Tepi kiri label harus di kanan tumpukan (tak ada yang ketutupan).
      expect(
        tester.getTopLeft(labelFinder).dx,
        greaterThanOrEqualTo(stackRight),
      );
    },
  );

  testWidgets('avatar lebih besar saat expanded, mengecil saat header menciut', (
    tester,
  ) async {
    final controller = ScrollController();
    await tester.pumpWidget(buildSubject(controller: controller));
    await tester.pumpAndSettle();

    final avatar = find.byType(GroupMemberAvatar).first;
    final expandedSize = tester.getSize(avatar).width;

    // Scroll melewati maxExtent → header collapse.
    controller.jumpTo(300.0);
    await tester.pumpAndSettle();

    final collapsedSize = tester.getSize(avatar).width;

    // Saat expanded jelas lebih besar; saat menciut menyusut ke ukuran app bar.
    expect(expandedSize, greaterThan(collapsedSize));
    expect(collapsedSize, lessThanOrEqualTo(25.0));
  });

  testWidgets('mengetuk tombol pengaturan memicu callback onSettings', (
    tester,
  ) async {
    var settingsTapped = false;
    await tester.pumpWidget(
      buildSubject(onSettings: () => settingsTapped = true),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(LucideIcons.settings2));
    await tester.pumpAndSettle();

    expect(settingsTapped, isTrue);
  });

  testWidgets(
    'saat headerLeading diberikan: tombol leading tampil di kiri atas',
    (tester) async {
      await tester.pumpWidget(
        buildSubject(
          headerLeading: const Icon(
            LucideIcons.chevronLeft,
            key: ValueKey('back'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('back')), findsOneWidget);
    },
  );

  group('pergantian tema', () {
    testWidgets('latar header memakai warna terang saat tema terang', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(theme: QurafyTheme.light, isDark: false),
      );
      await tester.pumpAndSettle();

      expect(headerBackgroundColor(tester), QurafyColors.light.paper);
    });

    testWidgets('latar header memakai warna gelap saat tema gelap', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(theme: QurafyTheme.dark, isDark: true),
      );
      await tester.pumpAndSettle();

      expect(headerBackgroundColor(tester), QurafyColors.dark.paper);
    });

    testWidgets(
      'latar header langsung pindah ke warna tema baru tanpa warna antara',
      (tester) async {
        // Terang dulu, lalu ganti ke gelap dalam satu pohon widget — persis
        // seperti pengguna menekan tombol ganti tema.
        await tester.pumpWidget(
          buildSubject(theme: QurafyTheme.light, isDark: false),
        );
        await tester.pumpAndSettle();
        expect(headerBackgroundColor(tester), QurafyColors.light.paper);

        await tester.pumpWidget(
          buildSubject(theme: QurafyTheme.dark, isDark: true),
        );

        // Periksa di TENGAH transisi tema (~100ms dari ~200ms). Di sinilah bug
        // "nyangkut" muncul: `context.colors.paper` masih ter-lerp sehingga
        // memberi abu-abu pudar, bukan warna target.
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          headerBackgroundColor(tester),
          QurafyColors.dark.paper,
          reason:
              'latar header tidak boleh memakai token tema yang sedang '
              'dianimasikan — harus langsung warna target',
        );

        await tester.pumpAndSettle();
        expect(headerBackgroundColor(tester), QurafyColors.dark.paper);

        // Dan sebaliknya: gelap → terang.
        await tester.pumpWidget(
          buildSubject(theme: QurafyTheme.light, isDark: false),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(headerBackgroundColor(tester), QurafyColors.light.paper);
        await tester.pumpAndSettle();
      },
    );
  });
}
