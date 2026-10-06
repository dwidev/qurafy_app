import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_detail/group_detail_cubit.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_detail/group_detail_state.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_detail_view.dart';

void main() {
  /// Menunggu pemuatan + beberapa frame, tanpa `pumpAndSettle`.
  ///
  /// Layar ini bisa memuat [AnimationController] berulang (titik berdenyut saat
  /// giliran orang lain), jadi `pumpAndSettle` tidak akan pernah tenang.
  Future<void> settleBriefly(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> pump(WidgetTester tester, {String? groupId}) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: Scaffold(
          body: GroupDetailView(
            groupId: groupId ?? GroupDummyData.estafetGroup.id,
          ),
        ),
      ),
    );
    await settleBriefly(tester);
  }

  testWidgets('jangkar persentase memimpin, fakta jadi baris tenang', (
    tester,
  ) async {
    await pump(tester);

    // Regresi: `'$group.memberCount'` tanpa kurung hanya meng-interpolasi
    // `$group` (seluruh objek), lalu menempelkan ".memberCount" apa adanya.
    expect(find.textContaining('KhatamGroup('), findsNothing);

    // Satu angka besar: persentase kemajuan.
    expect(find.text('42%'), findsOneWidget);
    // Fakta ukuran grup turun jadi satu baris bertitik pemisah.
    expect(find.textContaining('bagian terbuka'), findsOneWidget);
    expect(find.textContaining('hari lagi'), findsOneWidget);
  });

  testWidgets('mode Bersama menampilkan agregat tanpa dump grup', (
    tester,
  ) async {
    await pump(tester, groupId: GroupDummyData.bersamaGroup.id);

    expect(find.textContaining('KhatamGroup('), findsNothing);
    // Agregat "M dari N" hadir di baris fakta jangkar.
    expect(find.textContaining('7 dari 8'), findsOneWidget);
    expect(find.textContaining('hari lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tak ada carousel; giliran aktif satu-satunya kartu gelap', (
    tester,
  ) async {
    await pump(tester);

    // Carousel lama sudah tidak ada.
    expect(find.byType(PageView), findsNothing);
    // Anggota tetap terbaca sebagai daftar polos (gulir dulu: di atasnya ada
    // blok giliran aktif dan bilah "Bagian terbuka").
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await settleBriefly(tester);
    expect(find.text('Anggota'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('blok giliranmu tampil dengan aksi baca di dalamnya', (
    tester,
  ) async {
    await pump(tester);

    // Blok "giliranmu" memuat label status dan porsi bacaan hari ini.
    expect(find.text('Giliranmu berjalan'), findsOneWidget);
    expect(find.text('Al-Baqarah 41 – 60'), findsOneWidget);

    // Aksi baca hidup di dalam blok ini, bukan menggantung di dasar halaman.
    expect(find.text('Lanjut baca'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -4000));
    await settleBriefly(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('giliran berikutnya tampil sebagai baris berurutan', (
    tester,
  ) async {
    await pump(tester);

    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await settleBriefly(tester);

    expect(find.text('Giliran berikutnya'), findsOneWidget);
    expect(find.text('Al-Baqarah 81 – 100'), findsOneWidget);
    expect(find.textContaining('Hari 3'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inisial anggota memakai hijau lembut, bukan hitam pekat', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -1200));
    await settleBriefly(tester);

    // Header grup menampilkan avatar bertumpuk; inisialnya hijau lembut.
    final initials = tester.widget<Text>(find.text('KA').first);
    expect(initials.style?.color, isNot(const Color(0xFF0A0A0A)));
  });

  testWidgets('progres anggota tersembunyi diburamkan, bukan teks polos', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -1200));
    await settleBriefly(tester);

    // Anggota tanpa consent (Fajar, Rizki) → angka placeholder diburamkan.
    expect(find.byType(ImageFiltered), findsNWidgets(2));
    // Tetap terbaca "Tersembunyi" lewat semantik.
    final hidden = tester.widgetList<Semantics>(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Tersembunyi',
      ),
    );
    expect(hidden.length, 2);
  });

  // ── Kondisi giliran pengguna ────────────────────────────────────────────
  //
  // Empat keadaan harus dibedakan: giliranku berjalan, giliran orang lain,
  // giliranku terjadwal, dan giliranku selesai. Layar tidak boleh mengaku
  // "giliranmu" untuk porsi milik orang lain.

  /// Memompa view dengan keadaan buatan (tanpa cubit internal).
  Future<void> pumpWith(WidgetTester tester, GroupDetailState state) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = _TestGroupDetailCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: BlocProvider<GroupDetailCubit>.value(
          value: cubit,
          child: Scaffold(
            body: GroupDetailView(
              groupId: state.group!.id,
              provideCubit: false,
            ),
          ),
        ),
      ),
    );
    await settleBriefly(tester);
  }

  /// Memompa view dengan cubit pemberian sendiri — untuk keadaan galat yang
  /// `group`-nya null (tidak bisa lewat [pumpWith] yang butuh `group.id`).
  Future<void> pumpErrorCubit(
    WidgetTester tester,
    GroupDetailCubit cubit,
  ) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: BlocProvider<GroupDetailCubit>.value(
          value: cubit,
          child: const Scaffold(
            body: GroupDetailView(groupId: 'x', provideCubit: false),
          ),
        ),
      ),
    );
    await settleBriefly(tester);
  }

  testWidgets('giliran orang lain → kabar tenang, tanpa tombol baca', (
    tester,
  ) async {
    await pumpWith(tester, _stateWithRunningHolder('Aisyah'));

    // Bukan giliranku: label kabar menyebut pemegang, bukan "giliranmu".
    expect(find.textContaining('Sedang giliran Aisyah'), findsOneWidget);
    expect(find.textContaining('Giliranmu'), findsNothing);
    expect(find.text('Lanjut baca'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('giliranku terjadwal → blok tampil tanpa tombol baca', (
    tester,
  ) async {
    await pumpWith(tester, _stateWithMySlotStatus(RelayStatus.scheduled));

    // Terjadwal: ada blok giliran, tapi tidak ada tombol baca aktif.
    expect(find.textContaining('Giliranmu'), findsWidgets);
    expect(find.text('Lanjut baca'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('giliranku selesai → tombol baca lagi', (tester) async {
    await pumpWith(tester, _stateWithMySlotStatus(RelayStatus.done));

    expect(find.text('Selesai hari ini'), findsOneWidget);
    expect(find.text('Baca lagi hari ini'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tanpa giliran sama sekali → tidak mengaku giliranmu', (
    tester,
  ) async {
    // Slot hanya milik orang lain, tidak ada yang berjalan.
    await pumpWith(tester, _stateWithRunningHolder('Aisyah', running: false));

    expect(find.textContaining('Giliranmu'), findsNothing);
    expect(find.text('Lanjut baca'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ── Sudut pandang "aku orang lain" ──────────────────────────────────────
  //
  // Selama ini "aku" selalu 'Kamu'. Justru kasus terpenting: pengguna **bukan**
  // 'Kamu' — mis. login sebagai Aisyah. Maka porsi 'Kamu' harus jadi giliran
  // orang lain, dan porsi 'Aisyah' jadi giliranku.

  testWidgets('login sebagai Aisyah → porsi "Kamu" adalah giliran orang lain', (
    tester,
  ) async {
    await pumpWith(tester, _stateAsUser('Aisyah', holder: 'Kamu'));

    expect(find.textContaining('Sedang giliran Kamu'), findsOneWidget);
    expect(find.textContaining('Giliranmu'), findsNothing);
    expect(find.text('Lanjut baca'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login sebagai Aisyah → porsi "Aisyah" adalah giliranku', (
    tester,
  ) async {
    await pumpWith(tester, _stateAsUser('Aisyah', holder: 'Aisyah'));

    expect(find.textContaining('Giliranmu'), findsWidgets);
    expect(find.text('Lanjut baca'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ── Varian debug papan giliran ──────────────────────────────────────────
  //
  // Sakelar `GroupDummyData.turnScenario` harus benar-benar mengubah keadaan
  // yang dirender, bukan sekadar ada.

  testWidgets('turnScenario otherRunning → giliran orang lain', (tester) async {
    addTearDown(() => GroupDummyData.turnScenario = GroupTurnScenario.normal);
    GroupDummyData.turnScenario = GroupTurnScenario.otherRunning;
    await pump(tester);

    expect(find.textContaining('Sedang giliran Aisyah'), findsOneWidget);
    expect(find.text('Lanjut baca'), findsNothing);
  });

  testWidgets('turnScenario myTurnDone → tombol baca lagi', (tester) async {
    addTearDown(() => GroupDummyData.turnScenario = GroupTurnScenario.normal);
    GroupDummyData.turnScenario = GroupTurnScenario.myTurnDone;
    await pump(tester);

    expect(find.text('Selesai hari ini'), findsOneWidget);
    expect(find.text('Baca lagi hari ini'), findsOneWidget);
  });

  testWidgets('turnScenario myTurnScheduled → tanpa tombol baca', (
    tester,
  ) async {
    addTearDown(() => GroupDummyData.turnScenario = GroupTurnScenario.normal);
    GroupDummyData.turnScenario = GroupTurnScenario.myTurnScheduled;
    await pump(tester);

    expect(find.textContaining('Giliranmu'), findsWidgets);
    expect(find.text('Lanjut baca'), findsNothing);
  });

  // ── Porsi terbuka untuk diambil ────────────────────────────────────────

  testWidgets('porsi belum dipegang → bilah "Bagian terbuka" + tombol ambil', (
    tester,
  ) async {
    // Porsi terbuka di papan contoh (slot-4). Aku tak punya giliran hari ini,
    // jadi yang tampil adalah bilah "Bagian terbuka" berisi kartu geser.
    await pumpWith(tester, _stateWithOpenSlot());

    expect(find.text('Bagian terbuka'), findsOneWidget);
    // Kartu di bilah membawa tombol "Ambil" (bukan kartu besar), dan kedua
    // bagian terbuka tampil sebagai daftar geser.
    expect(find.text('Ambil'), findsNWidgets(2));
    expect(find.text('Al-Baqarah 61 – 80'), findsOneWidget);
    // Slot kedua hanya muncul di bilah, tidak lagi dobel di "Giliran berikutnya".
    expect(find.text('Al-Baqarah 81 – 100'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tekan ambil giliran → porsi jadi milikku, porsi terbuka berkurang',
    (tester) async {
      await pumpWith(tester, _stateWithOpenSlot());

      // Dua porsi terbuka semula.
      expect(find.text('Bagian terbuka'), findsOneWidget);
      expect(find.text('Ambil'), findsNWidgets(2));

      await tester.tap(find.text('Ambil').first);
      await settleBriefly(tester);

      // Setelah diambil: porsi itu jadi giliranku (berjalan) dan keluar dari
      // bilah; sisa satu porsi terbuka lain tetap bisa diambil.
      expect(find.text('Ambil'), findsOneWidget);
      expect(find.text('Lanjut baca'), findsOneWidget);
    },
  );

  testWidgets('bilah terbuka tetap tampil walau aku sedang giliranku berjalan', (
    tester,
  ) async {
    // Aku sedang berjalan (kartu "Lanjut baca" tampil) DAN ada porsi terbuka.
    // Bagian terbuka harus tetap tampil — bukan tergerus oleh state giliranku.
    await pumpWith(tester, _stateWithMyTurnAndOpenSlot());

    expect(find.text('Lanjut baca'), findsOneWidget);
    expect(find.text('Bagian terbuka'), findsOneWidget);
    expect(find.text('Ambil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bagian lintas surat ditulis penuh (Al-Baqarah → Ali Imran)', (
    tester,
  ) async {
    await pumpWith(tester, _stateWithCrossSurahOpenSlot());

    // Rentang dua surah tampil utuh, bukan dipotong jadi "Ali Im…".
    expect(find.text('Al-Baqarah 281 – Ali Imran 20'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nama surah Arab menempel ke tepi kanan baris', (tester) async {
    await pumpWith(tester, _stateWithCrossSurahOpenSlot());

    // Arab lintas surah (dua nama, dipisah titik tengah) harus mentok kanan:
    // tepi kanannya sejajar tepi kanan tombol "Ambil", bukan mengambang di
    // tengah dengan celah. Dua nama itu satu Text.rich (textSpan, bukan data).
    String? plain(Text t) {
      if (t.data != null) return t.data;
      final buf = StringBuffer();
      t.textSpan?.visitChildren((s) {
        if (s is TextSpan && s.text != null) buf.write(s.text);
        return true;
      });
      return buf.toString();
    }

    final arabic = find.byWidgetPredicate(
      (w) =>
          w is Text &&
          (plain(w)?.contains('آل عمران') ?? false) &&
          (plain(w)?.contains('البقرة') ?? false),
    );
    expect(arabic, findsOneWidget, reason: 'dua nama Arab harus tampil');

    // Baris rentang ayat: Latin (Expanded) + jarak + Arab. Arab ditaruh di
    // ujung kanan baris, jadi tepi kanannya harus menyentuh tepi kanan baris —
    // bukan mengambang dengan celah di tengah.
    final row = find.ancestor(of: arabic, matching: find.byType(Row));
    expect(row, findsWidgets);
    final rowRight = tester.getRect(row.first).right;
    final arabicRight = tester.getRect(arabic).right;

    expect(
      (arabicRight - rowRight).abs() < 1.0,
      isTrue,
      reason:
          'tepi kanan Arab ($arabicRight) harus mentok tepi kanan baris '
          '($rowRight)',
    );
  });

  // ── Kedip saat giliran orang lain ──────────────────────────────────────

  testWidgets('giliran orang lain → titik status berdenyut (ada animasi)', (
    tester,
  ) async {
    await pumpWith(tester, _stateWithRunningHolder('Aisyah'));

    // Berdenyut = ada FadeTransition hidup di titik status. Bukti tak langsung:
    // frame berikutnya terus berubah tanpa perlu aksi pengguna.
    expect(find.byType(FadeTransition), findsWidgets);
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('giliran orang lain → titik kedip hijau (accent), bukan putih', (
    tester,
  ) async {
    await pumpWith(tester, _stateWithRunningHolder('Aisyah'));

    // Ambil warna aksen dari tema yang benar-benar dipakai pohon widget.
    final context = tester.element(
      find.textContaining('Sedang giliran Aisyah'),
    );
    final accent = context.colors.accent;

    // Titik berdenyut ada di dalam FadeTransition; warnanya harus aksen hijau.
    final dot = find.descendant(
      of: find.byType(FadeTransition),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == accent,
      ),
    );
    expect(
      dot,
      findsWidgets,
      reason: 'titik kedip giliran orang lain harus hijau (accent)',
    );
  });

  // ── Bersama tanpa tujuan hari ini ──────────────────────────────────────

  testWidgets('Bersama tanpa tujuan hari ini → kartu tenang, bukan lubang', (
    tester,
  ) async {
    await pumpWith(tester, _bersamaState(withToday: false));

    // Zona 3 harus tetap terisi kartu tenang, bukan kosong.
    expect(find.text('Tak ada giliran hari ini'), findsOneWidget);
    expect(find.textContaining('sedang giliran'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bersama dengan tujuan hari ini → blok bacaan bersama', (
    tester,
  ) async {
    await pumpWith(tester, _bersamaState(withToday: true));

    expect(find.text('Bacaan hari ini'), findsOneWidget);
    // Kartu tenang tak ikut tampil bersamaan.
    expect(find.text('Tak ada giliran hari ini'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ── Zona pengaturan: peran host ────────────────────────────────────────

  testWidgets('host melihat "Kelola grup" & "Undang anggota"', (tester) async {
    await pumpWith(tester, _stateWithRunningHolder('Aisyah'));

    // Baris pengaturan ada di dasar daftar — gulir sampai "Undang anggota"
    // (paling bawah) supaya keduanya terbangun.
    await tester.scrollUntilVisible(
      find.text('Undang anggota'),
      300.0,
      scrollable: find.byType(Scrollable).first,
    );

    // `estafetGroup` dipegang host (`isHost: true`).
    expect(find.text('Kelola grup'), findsOneWidget);
    expect(find.text('Undang anggota'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('anggota biasa tak melihat "Kelola grup"', (tester) async {
    final base = _stateWithRunningHolder('Aisyah');
    // Grup arsip dipegang bukan-host — dipakai sebagai contoh anggota biasa.
    await pumpWith(
      tester,
      GroupDetailState(
        isLoading: false,
        group: GroupDummyData.archivedGroup,
        members: base.members,
        relaySlots: base.relaySlots,
      ),
    );

    // Gulir sampai dasar untuk memastikan barisnya memang tak dibangun.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1200));
    await settleBriefly(tester);

    expect(find.text('Kelola grup'), findsNothing);
    expect(find.text('Undang anggota'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Keluar grup" tetap ada di luar daftar pengaturan host', (
    tester,
  ) async {
    // "Keluar grup" hanya muncul bila penampung memberi `onLeaveGroup`.
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = _stateWithRunningHolder('Aisyah');
    final cubit = _TestGroupDetailCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: BlocProvider<GroupDetailCubit>.value(
          value: cubit,
          child: Scaffold(
            body: GroupDetailView(
              groupId: state.group!.id,
              provideCubit: false,
              onLeaveGroup: () {},
            ),
          ),
        ),
      ),
    );
    await settleBriefly(tester);

    await tester.scrollUntilVisible(
      find.text('Keluar grup'),
      300.0,
      scrollable: find.byType(Scrollable).first,
    );

    // Keluar bukan bagian "Pengaturan host" — gerbangnya tetap tampil.
    expect(find.text('Keluar grup'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ── Keadaan galat + coba lagi ──────────────────────────────────────────

  testWidgets('galat pemuatan → pesan + tombol "Coba lagi", bukan skeleton', (
    tester,
  ) async {
    await pumpErrorCubit(
      tester,
      _RecordingCubit(
        const GroupDetailState(
          isLoading: false,
          error: 'Gagal memuat detail grup. Periksa koneksimu lalu coba lagi.',
        ),
      ),
    );

    expect(find.text('Gagal memuat grup'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    // Kerangka memuat tidak boleh muncul saat galat.
    expect(find.text('Tak ada giliran hari ini'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menekan "Coba lagi" memicu pemuatan ulang lewat cubit', (
    tester,
  ) async {
    final cubit = _RecordingCubit(
      const GroupDetailState(
        isLoading: false,
        error: 'Gagal memuat detail grup.',
      ),
    );
    await pumpErrorCubit(tester, cubit);

    await tester.tap(find.text('Coba lagi'));
    await settleBriefly(tester);

    expect(cubit.retryCount, 1, reason: 'tombol harus memanggil retry()');
    expect(tester.takeException(), isNull);
  });

  // ── Kondisi app lewat skenario detail (dipakai tombol debug demo) ──────
  //
  // Tombol debug ada di tab "Bareng" (satu tempat, dikelompokkan). Berkas ini
  // menguji efeknya: tiap nilai [GroupDetailScenario] memaksa satu keadaan UI.

  testWidgets('skenario "gagal memuat" → galat + tombol "Coba lagi"', (
    tester,
  ) async {
    GroupDummyData.detailScenario = GroupDetailScenario.error;
    addTearDown(
      () => GroupDummyData.detailScenario = GroupDetailScenario.normal,
    );

    await pump(tester);

    expect(find.text('Gagal memuat grup'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skenario "target terlewat" → teks netral', (tester) async {
    GroupDummyData.detailScenario = GroupDetailScenario.targetPassed;
    addTearDown(
      () => GroupDummyData.detailScenario = GroupDetailScenario.normal,
    );

    await pump(tester);

    expect(find.textContaining('lewat target'), findsWidgets);
    expect(find.textContaining('0 hari lagi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skenario "khatam berhasil" → kartu perayaan', (tester) async {
    GroupDummyData.detailScenario = GroupDetailScenario.estafetComplete;
    addTearDown(
      () => GroupDummyData.detailScenario = GroupDetailScenario.normal,
    );

    await pump(tester);

    expect(find.textContaining('Khatam berhasil'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  // ── Target lewat & khatam berhasil ─────────────────────────────────────

  testWidgets('target terlewat → teks netral "lewat target", bukan "0 hari"', (
    tester,
  ) async {
    await pumpWith(
      tester,
      _estafetStateWithProgress(percent: 40, pastDue: true),
    );

    await tester.drag(find.byType(ListView).first, const Offset(0, -80));
    await settleBriefly(tester);

    expect(find.textContaining('lewat target'), findsWidgets);
    expect(find.textContaining('0 hari lagi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grup 100% → kartu "Khatam berhasil" menggantikan Zona 3', (
    tester,
  ) async {
    await pumpWith(tester, _estafetStateWithProgress(percent: 100));

    expect(find.textContaining('Khatam berhasil'), findsWidgets);
    // Keadaan giliran biasa tidak lagi tampil saat grup tuntas.
    expect(find.text('Tak ada giliran hari ini'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ── Pintu masuk ke papan giliran ───────────────────────────────────────

  testWidgets('ada tautan "Lihat semua giliran" saat porsi banyak', (
    tester,
  ) async {
    await pump(tester);

    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await settleBriefly(tester);

    expect(find.text('Lihat semua giliran'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ── Nuansa Qurani: nama surah Arab ─────────────────────────────────────

  testWidgets('blok giliran menampilkan nama surah Arab (RTL)', (tester) async {
    await pump(tester);

    // Surah slot hari ini Al-Baqarah → arabicName "البقرة".
    final arabic = tester.widgetList<Text>(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.data != null &&
            w.data!.contains(RegExp(r'[\u0600-\u06FF]')),
      ),
    );
    expect(arabic, isNotEmpty, reason: 'harus ada teks Arab');
    // Nama surah Arab ditampilkan kanan-ke-kiri.
    expect(
      arabic.any((t) => t.textDirection == TextDirection.rtl),
      isTrue,
      reason: 'nama surah Arab harus RTL',
    );
  });

  // ── Kartu giliran: semua bergradasi gelap, dibedakan oleh sinyal isi ────

  /// Hitung berapa kontainer yang memakai gradasi (kartu gelap).
  int gradasiCount(WidgetTester tester) {
    var n = 0;
    for (final w in tester.widgetList<Container>(find.byType(Container))) {
      final dec = w.decoration;
      if (dec is BoxDecoration && dec.gradient != null) n++;
    }
    return n;
  }

  testWidgets('giliran aktif → kartu gradasi gelap + tombol baca', (
    tester,
  ) async {
    // Keadaan bawaan estafet: giliranku sedang berjalan.
    await pump(tester);

    expect(find.text('Giliranmu berjalan'), findsOneWidget);
    expect(
      gradasiCount(tester),
      greaterThan(0),
      reason: 'kartu giliran tampil sebagai kartu gelap',
    );
    // Aksi baca hidup di dalam kartu ini.
    expect(find.text('Lanjut baca'), findsOneWidget);
  });

  testWidgets(
    'giliran terjadwal (terkunci) → kartu gelap + gembok, tanpa baca',
    (tester) async {
      // Aku punya giliran hari ini, tapi belum dibuka jamnya.
      await pumpWith(tester, _stateWithMySlotStatus(RelayStatus.scheduled));

      expect(find.text('Giliranmu hari ini'), findsOneWidget);
      // Kartu tetap versi gelap, sama seperti kartu lain.
      expect(
        gradasiCount(tester),
        greaterThan(0),
        reason: 'semua kartu giliran memakai gradasi gelap',
      );
      // Keterangan bergembok ikut tampil, dan tak ada tombol baca.
      expect(find.byIcon(LucideIcons.lock), findsWidgets);
      expect(find.text('Lanjut baca'), findsNothing);
    },
  );
}

/// Keadaan: dua porsi terbuka (belum dipegang), aku tak punya giliran hari
/// ini. Menampilkan bilah "Bagian terbuka" berisi kartu-kartu geser.
GroupDetailState _stateWithOpenSlot() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return GroupDetailState(
    isLoading: false,
    group: GroupDummyData.estafetGroup,
    members: GroupDummyData.membersFor(KhatamGroupMode.estafet),
    relaySlots: [
      KhatamRelaySlot(
        id: 'open-1',
        dayNumber: 2,
        date: today,
        timeRange: '14:00 – 22:00',
        verseRange: 'Al-Baqarah 61 – 80',
        status: RelayStatus.scheduled,
        isOpenForRelay: true,
      ),
      KhatamRelaySlot(
        id: 'open-2',
        dayNumber: 3,
        date: today.add(const Duration(days: 1)),
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 81 – 100',
        status: RelayStatus.scheduled,
        isOpenForRelay: true,
      ),
    ],
  );
}

/// Keadaan: giliranku sedang berjalan DAN ada satu porsi terbuka yang bisa
/// diambil. Membuktikan bilah "Bagian terbuka" tak disembunyikan oleh giliranku.
GroupDetailState _stateWithMyTurnAndOpenSlot() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return GroupDetailState(
    isLoading: false,
    group: GroupDummyData.estafetGroup,
    members: GroupDummyData.membersFor(KhatamGroupMode.estafet),
    relaySlots: [
      KhatamRelaySlot(
        id: 'mine-1',
        dayNumber: 2,
        date: today,
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 41 – 60',
        status: RelayStatus.running,
        holderName: 'Kamu',
      ),
      KhatamRelaySlot(
        id: 'open-1',
        dayNumber: 2,
        date: today,
        timeRange: '14:00 – 22:00',
        verseRange: 'Al-Baqarah 61 – 80',
        status: RelayStatus.scheduled,
        isOpenForRelay: true,
      ),
    ],
  );
}

/// Keadaan: satu porsi terbuka yang melintasi dua surah.
GroupDetailState _stateWithCrossSurahOpenSlot() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return GroupDetailState(
    isLoading: false,
    group: GroupDummyData.estafetGroup,
    members: GroupDummyData.membersFor(KhatamGroupMode.estafet),
    relaySlots: [
      KhatamRelaySlot(
        id: 'open-cross',
        dayNumber: 3,
        date: today.add(const Duration(days: 1)),
        timeRange: '14:00 – 22:00',
        verseRange: 'Al-Baqarah 281 – Ali Imran 20',
        startSurah: 2,
        startVerse: 281,
        endSurah: 3,
        endVerse: 20,
        status: RelayStatus.scheduled,
        isOpenForRelay: true,
      ),
    ],
  );
}

/// Cubit uji: menyalakan [state] apa adanya tanpa memuat data contoh.
class _TestGroupDetailCubit extends GroupDetailCubit {
  _TestGroupDetailCubit(GroupDetailState state) : super('test') {
    emit(state);
  }
}

/// Keadaan: aku adalah [meName], dan porsi hari ini dipegang [holder].
///
/// Berguna untuk menguji sudut pandang pengguna selain 'Kamu'.
GroupDetailState _stateAsUser(
  String meName, {
  required String holder,
  RelayStatus status = RelayStatus.running,
}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return GroupDetailState(
    isLoading: false,
    group: GroupDummyData.estafetGroup,
    members: [
      for (final member in GroupDummyData.membersFor(KhatamGroupMode.estafet))
        member.copyWith(isMe: member.name == meName),
    ],
    relaySlots: [
      KhatamRelaySlot(
        id: 'only-1',
        dayNumber: 2,
        date: today,
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 41 – 60',
        status: status,
        holderName: holder,
      ),
    ],
  );
}

/// Keadaan: slot hari ini dipegang [holder] (bukan aku), opsional berjalan.
GroupDetailState _stateWithRunningHolder(String holder, {bool running = true}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return GroupDetailState(
    isLoading: false,
    group: GroupDummyData.estafetGroup,
    members: GroupDummyData.membersFor(KhatamGroupMode.estafet),
    relaySlots: [
      KhatamRelaySlot(
        id: 'other-1',
        dayNumber: 2,
        date: today,
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 41 – 60',
        status: running ? RelayStatus.running : RelayStatus.scheduled,
        holderName: holder,
      ),
    ],
  );
}

/// Keadaan: satu slot hari ini milik "Kamu" dengan [status] tertentu.
GroupDetailState _stateWithMySlotStatus(RelayStatus status) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return GroupDetailState(
    isLoading: false,
    group: GroupDummyData.estafetGroup,
    members: GroupDummyData.membersFor(KhatamGroupMode.estafet),
    relaySlots: [
      KhatamRelaySlot(
        id: 'mine-1',
        dayNumber: 2,
        date: today,
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 41 – 60',
        status: status,
        holderName: 'Kamu',
      ),
    ],
  );
}

/// Keadaan: grup Bersama, dengan atau tanpa tujuan hari ini.
GroupDetailState _bersamaState({required bool withToday}) {
  return GroupDetailState(
    isLoading: false,
    group: GroupDummyData.bersamaGroup,
    members: GroupDummyData.membersFor(KhatamGroupMode.bersama),
    bersamaToday: withToday ? GroupDummyData.bersamaToday : null,
    bersamaAggregate: GroupDummyData.bersamaAggregate,
  );
}

/// Keadaan: grup Estafet dengan [percent] kemajuan; [pastDue] memundurkan
/// tanggal target supaya `daysRemaining == 0`.
GroupDetailState _estafetStateWithProgress({
  required int percent,
  bool pastDue = false,
}) {
  final base = GroupDummyData.estafetGroup;
  return GroupDetailState(
    isLoading: false,
    group: base.copyWith(
      collectiveProgressPercent: percent,
      targetDate: pastDue
          ? DateTime.now().subtract(const Duration(days: 2))
          : base.targetDate,
    ),
    members: GroupDummyData.membersFor(KhatamGroupMode.estafet),
    relaySlots: GroupDummyData.relaySlots,
  );
}

/// Cubit uji yang mencatat berapa kali [retry] dipanggil — untuk menguji tombol
/// "Coba lagi" tanpa memuat data sungguhan.
class _RecordingCubit extends GroupDetailCubit {
  _RecordingCubit(GroupDetailState state) : super('x') {
    emit(state);
  }

  int retryCount = 0;

  @override
  void retry() {
    retryCount++;
  }
}
