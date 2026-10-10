import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_detail_view.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_member_avatar.dart';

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
  }) {
    return MaterialApp(
      theme: QurafyTheme.light,
      home: Scaffold(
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
              ),
            ),
            SliverToBoxAdapter(
              child: Container(height: 1200.0, color: Colors.white),
            ),
          ],
        ),
      ),
    );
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
}
