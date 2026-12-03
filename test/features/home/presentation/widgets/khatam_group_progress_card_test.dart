import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/home/presentation/widgets/khatam_group_progress_card.dart';
import 'package:qurafy_app/features/home/presentation/widgets/quick_reading_card.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_member_avatar.dart';

/// Kartu Khatam Bareng punya empat wujud. Tes ini mengunci masing-masing agar
/// dashboard tidak pernah menampilkan wujud yang salah — terutama jangan sampai
/// kartu "dimuat" muncul saat grup benar-benar kosong.
void main() {
  final group = KhatamGroup(
    id: 'g1',
    name: 'Khatam Keluarga',
    mode: KhatamGroupMode.estafet,
    targetDate: DateTime(2026, 3, 1),
    memberCount: 6,
    collectiveProgressPercent: 42,
    members: const [
      KhatamGroupMember(
        id: 'm1',
        name: 'Fahmi',
        isHost: true,
        hasConsent: true,
        isMe: true,
        progressPercent: 48,
      ),
      KhatamGroupMember(
        id: 'm2',
        name: 'Aisyah',
        isHost: false,
        hasConsent: true,
        progressPercent: 55,
      ),
    ],
  );

  Future<void> pumpCard(
    WidgetTester tester, {
    KhatamGroup? group,
    bool isLoading = false,
    String? errorMessage,
    VoidCallback? onRetry,
    VoidCallback? onTap,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            // `Align` + `Column` mengecilkan kartu agar tinggi intrinsiknya
            // bisa diukur; tanpa ini `Scaffold.body` meregangkannya setinggi
            // layar uji.
            child: Align(
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KhatamGroupProgressCard(
                    group: group,
                    isLoading: isLoading,
                    errorMessage: errorMessage,
                    onRetry: onRetry,
                    onTap: onTap,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // Kerangka memuat memakai `QfShimmer` yang beranimasi terus-menerus, jadi
    // `pumpAndSettle` tak akan pernah selesai. `pump` sekali cukup untuk
    // membangun widget dan memeriksa isinya.
    await tester.pump();
  }

  testWidgets('wujud dimuat: nama, progres besar, dan metadata', (
    tester,
  ) async {
    await pumpCard(tester, group: group);

    // Nama grup wajib ada — ini identitas kartu, bukan sesuatu yang boleh hilang.
    expect(find.text('Khatam Keluarga'), findsOneWidget);
    expect(find.text('Estafet'), findsOneWidget);
    // Progres jadi bintang: angka persen besar + keterangan singkat.
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('selesai'), findsOneWidget);
    // Jumlah anggota ikut kepala, bukan diulang di kaki.
    expect(find.text('6 anggota'), findsOneWidget);
    // Metadata di kaki: tanggal target.
    expect(find.textContaining('Target'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hierarki: angka besar di atas bilah, metadata di kaki', (
    tester,
  ) async {
    await pumpCard(tester, group: group);

    final nameY = tester.getTopLeft(find.text('Khatam Keluarga')).dy;
    final percentY = tester.getTopLeft(find.text('42%')).dy;
    final metaY = tester.getTopLeft(find.textContaining('Target')).dy;
    expect(percentY, greaterThan(nameY)); // kepala → badan
    expect(metaY, greaterThan(percentY)); // badan → kaki

    // Persen jauh lebih besar dari nama grup — inilah fokus kartu.
    final percentSize = tester.widget<Text>(find.text('42%')).style!.fontSize!;
    final nameSize = tester
        .widget<Text>(find.text('Khatam Keluarga'))
        .style!
        .fontSize!;
    expect(percentSize, greaterThan(nameSize * 1.5));
  });

  testWidgets('metadata: tanggal target dan chip Host', (tester) async {
    final hosted = KhatamGroup(
      id: 'g3',
      name: 'Grup Saya',
      mode: KhatamGroupMode.estafet,
      targetDate: DateTime(2026, 11, 4),
      memberCount: 6,
      collectiveProgressPercent: 10,
      isHost: true,
    );

    await pumpCard(tester, group: hosted);

    expect(find.textContaining('4 Nov 2026'), findsOneWidget);
    // Peran host ditandai — kini sebagai keterangan, bukan chip kecil.
    expect(find.text('Kamu host grup ini'), findsOneWidget);
    // Mode tidak diulang di metadata — cukup di badge.
    expect(find.text('Estafet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bukan host: keterangan host tidak muncul', (tester) async {
    // Fixture `group` memuat anggota `isMe && isHost`, jadi ia justru **host**
    // menurut `viewerIsHost`. Untuk menguji penonton biasa, roster-nya dibuat
    // tanpa host.
    final notHost = group.copyWith(
      isHost: false,
      members: const [
        KhatamGroupMember(
          id: 'm1',
          name: 'Aisyah',
          isHost: false,
          hasConsent: true,
          progressPercent: 48,
        ),
      ],
    );

    await pumpCard(tester, group: notHost);

    expect(find.text('Kamu host grup ini'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('avatar anggota bertumpuk renggang, tidak saling menelan', (
    tester,
  ) async {
    await pumpCard(tester, group: group);

    final avatars = find.byType(GroupMemberAvatar);
    expect(avatars, findsWidgets);

    final count = tester.widgetList<GroupMemberAvatar>(avatars).length;
    final lefts = <double>[
      for (var i = 0; i < count; i++) tester.getTopLeft(avatars.at(i)).dx,
    ]..sort();

    expect(lefts.length, greaterThanOrEqualTo(2));
    final size = tester.getSize(avatars.first).width;

    // Avatar bertumpuk seperti deret anggota di halaman Khatam lain, tetapi
    // tidak sampai saling menelan: tumpang-tindih antara ~1/3 dan ~1/2
    // diameter. Dulu 10 px pada 32 px (≈31%) — wajah saling menimpa dan tepi
    // kartunya terasa mepet; kini 20 px pada 34 px (≈59%) supaya tiap inisial
    // tetap terbaca utuh.
    for (var i = 1; i < lefts.length; i++) {
      final step = lefts[i] - lefts[i - 1];
      expect(step / size, greaterThanOrEqualTo(0.5));
      expect(step / size, lessThanOrEqualTo(0.65));
    }
  });

  testWidgets('wujud kosong: ajakan ikut grup, tanpa keadaan', (tester) async {
    await pumpCard(tester, group: null);

    expect(find.text('Belum ikut Khatam Bareng'), findsOneWidget);
    expect(find.text('Menunggu'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wujud memuat: kerangka, bukan kartu ajakan', (tester) async {
    await pumpCard(tester, group: null, isLoading: true);

    expect(find.text('Belum ikut Khatam Bareng'), findsNothing);
    expect(find.text('Menunggu'), findsNothing);
    // Batang kerangka.
    expect(find.byType(QfSkeleton), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grup belum dimulai: ajakan menunggu, tanpa angka progres', (
    tester,
  ) async {
    final notStarted = KhatamGroup(
      id: 'g2',
      name: 'Grup Menunggu',
      mode: KhatamGroupMode.estafet,
      targetDate: DateTime(2026, 5, 1),
      memberCount: 3,
      collectiveProgressPercent: 0,
      isStarted: false,
    );

    await pumpCard(tester, group: notStarted);

    expect(find.text('Grup Menunggu'), findsOneWidget);
    expect(find.textContaining('Menunggu host memulai'), findsOneWidget);
    // Tak ada angka progres saat grup belum berjalan.
    expect(find.text('0%'), findsNothing);
    expect(find.text('selesai'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kartu bisa diketuk', (tester) async {
    var taps = 0;
    await pumpCard(tester, group: group, onTap: () => taps++);

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(taps, 1);
  });

  testWidgets('tidak meluber di lebar 320px', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCard(tester, group: group);

    expect(tester.takeException(), isNull);
  });

  testWidgets('kartu grup tidak menampilkan sesi baca', (tester) async {
    // Sesi grup milik **porsi**, bukan grup — tempatnya di kartu "Giliranku".
    // Kartu Home hanya memuat progres kolektif, jadi tidak boleh ada baris
    // sesi/riwayat di sini.
    await pumpCard(tester, group: group);

    expect(find.byType(QuickReadingCard), findsNothing);
    expect(find.textContaining('Sesi'), findsNothing);
    expect(find.textContaining('Terakhir dibaca'), findsNothing);
    expect(find.byIcon(LucideIcons.history), findsNothing);
  });

  testWidgets('gagal memuat menampilkan tombol coba lagi, bukan skeleton', (
    tester,
  ) async {
    var retried = false;

    await pumpCard(
      tester,
      errorMessage: 'Tidak dapat terhubung ke server.',
      onRetry: () => retried = true,
    );

    expect(find.text('Khatam Quran Grup'), findsOneWidget);
    expect(find.text('Gagal memuat data'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.byType(QfSkeleton), findsNothing);

    await tester.tap(find.text('Coba lagi'));
    expect(retried, isTrue);
  });
}
