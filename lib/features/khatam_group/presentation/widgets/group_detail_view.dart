import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/date_formatters.dart';

import '../../domain/entities/khatam_bersama_today.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../../domain/entities/khatam_relay_board.dart';
import '../../domain/entities/khatam_relay_slot.dart';
import '../bloc/group_detail/group_detail_bloc.dart';
import 'group_member_avatar.dart';
import 'group_member_tile.dart';
import 'my_turn_deck.dart';

/// Isi layar Detail grup (`docs` §6 & §8).
///
/// Dipakai sebagai isi tab "Bareng" (lewat `KhatamGroupHomePage`) sekaligus
/// oleh rute tautan langsung. Tidak memegang Scaffold maupun AppBar.
///
/// Bahasa visual: latar `paper` polos, seluruh konten mengalir langsung dengan
/// pemisah tipis dan **tanpa kartu gelap atau kartu terangkat**. Susunannya:
/// kepala grup → jangkar kemajuan (satu angka besar + bilah) → giliranmu hari
/// ini → daftar giliran berikutnya (mode Estafet) → daftar anggota →
/// pengaturan. Hierarki dibangun dari ukuran dan bobot, satu aksen hijau hemat
/// (bilah + centang), tanpa serif.
///
/// Zona "giliranmu" ditentukan `RelaySlot.isMe` (`docs/api-contract.md`
/// §3.20.0) — **bukan** `status`, yang sejak §3.20.0 memakai `scheduled` untuk
/// giliran hari ini yang belum diambil dan `running` untuk yang sudah diambil:
///  - porsi HARI INI milikku (`isMe:true`), apa pun statusnya → blok + tombol
///    baca ("Mulai baca" saat `scheduled`, "Lanjut baca" saat `running`, dst.);
///  - porsi hari ini bukan milikku → kartu terbuka/anggota lain;
///  - tak ada porsi hari ini untukku → kartu tenang.
///
/// `timeRange` selalu disajikan sebagai **perkiraan**; yang mengikat adalah
/// `date` (selesai sebelum 24:00). Tombol baca tak pernah disembunyikan di luar
/// `timeRange`.
///
/// Yang tidak pernah tampil: peringkat, daftar penunggak, dan angka anggota
/// tanpa consent (label "Tersembunyi") — lihat `docs/khatam-group-ui.md` §2.
class GroupDetailView extends StatelessWidget {
  final String groupId;

  /// Dipanggil saat pengguna keluar grup, agar penampung bisa pindah ke
  /// keadaan kosong.
  final VoidCallback? onLeaveGroup;

  /// Dipanggil setelah host **menghapus permanen** grup dan server
  /// mengonfirmasi. Penampung memakainya untuk kembali ke tab "Bareng" (mis.
  /// memuat ulang grup aktif sehingga layar jatuh ke keadaan kosong). Bila
  /// `null`, view mencoba navigasi sendiri (pop, atau ke tab "Bareng").
  final VoidCallback? onGroupDeleted;

  /// Tombol opsional di kiri judul grup — mis. tombol "kembali" pada rute
  /// tautan langsung.
  final Widget? headerLeading;

  /// Bila `false`, view memakai `GroupDetailBloc` yang sudah disediakan
  /// pemanggil (mis. oleh [KhatamGroupStage] yang berpindah antara lobby dan
  /// detail). Bila `true` (bawaan), view membuat bloc-nya sendiri.
  final bool provideCubit;

  const GroupDetailView({
    super.key,
    required this.groupId,
    this.onLeaveGroup,
    this.onGroupDeleted,
    this.headerLeading,
    this.provideCubit = true,
  });

  @override
  Widget build(BuildContext context) {
    final body = _GroupDetailBody(
      onLeaveGroup: onLeaveGroup,
      onGroupDeleted: onGroupDeleted,
      headerLeading: headerLeading,
    );
    if (!provideCubit) {
      return body;
    }
    return BlocProvider(
      create: (_) =>
          GetIt.I<GroupDetailBloc>(param1: groupId)
            ..add(const LoadGroupDetail()),
      child: body,
    );
  }
}

class _GroupDetailBody extends StatelessWidget {
  final VoidCallback? onLeaveGroup;
  final VoidCallback? onGroupDeleted;
  final Widget? headerLeading;

  const _GroupDetailBody({
    this.onLeaveGroup,
    this.onGroupDeleted,
    this.headerLeading,
  });

  void _openReader(BuildContext context, KhatamRelaySlot slot) {
    final group = context.read<GroupDetailBloc>().state.group;
    if (group == null) return;

    // Bila porsi ini milik pemanggil dan sudah punya sesi baca, `resumeFrom`
    // berisi ayat lanjutan (ujung sesi terjauh + 1, §3.20.0). Reader lalu
    // membuka & auto-scroll ke posisi itu alih-alih awal porsi.
    final resume = slot.resumeFrom;

    AppNavigator.openGroupFocusModeSheet(
      context: context,
      groupId: group.id,
      slotId: slot.id,
      title: slot.verseRange,
      startSurah: slot.start?.surah ?? 1,
      startVerse: slot.start?.verse ?? 1,
      startPage: slot.start?.page,
      endSurah: slot.end?.surah ?? 1,
      endVerse: slot.end?.verse ?? 1,
      endPage: slot.end?.page,
      resumeSurah: resume?.surah,
      resumeVerse: resume?.verse,
      resumePage: resume?.page,
      resumeJuz: resume?.juz,
    );
  }

  /// Tumpukan "Giliranku": [MyTurnDeck] (mekanik swipe) yang isinya kartu
  /// [_MyTurnBlock] per giliran. Index awal diarahkan ke giliran **belum tuntas**
  /// paling awal (paling mendesak); kartu `done` yang lebih tua mengintip kiri.
  ///
  /// [justCompletedSlotId] = id kartu yang baru selesai dibaca; deck
  /// menggesernya halus ke belakang saat id itu berubah (bukan karena swipe).
  Widget _myTurnDeck(
    BuildContext context,
    List<KhatamRelaySlot> slots, {
    String? justCompletedSlotId,
  }) {
    final initialIndex = () {
      final firstUnfinished = slots.indexWhere((s) => !s.isDone);
      if (firstUnfinished >= 0) return firstUnfinished;
      return slots.isEmpty ? 0 : slots.length - 1;
    }();
    final completedIndex = justCompletedSlotId == null
        ? null
        : slots.indexWhere((s) => s.id == justCompletedSlotId);
    return MyTurnDeck(
      count: slots.length,
      initialIndex: initialIndex,
      completedIndex: (completedIndex != null && completedIndex >= 0)
          ? completedIndex
          : null,
      itemBuilder: (context, index) => _MyTurnBlock(
        slot: slots[index],
        onRead: () => _openReader(context, slots[index]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocListener<GroupDetailBloc, GroupDetailState>(
      listenWhen: (previous, current) => current.deleted && !previous.deleted,
      listener: (context, state) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Grup dihapus permanen.')));
        // Penampung (mis. tab "Bareng") tahu cara kembali dengan benar: memuat
        // ulang grup aktif sehingga layar jatuh ke keadaan kosong. Bila tak ada
        // penampung yang menangani, barulah view navigasi sendiri.
        if (onGroupDeleted != null) {
          onGroupDeleted!();
          return;
        }
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRouter.khatamGroupListPath);
        }
      },
      child: BlocBuilder<GroupDetailBloc, GroupDetailState>(
        builder: (context, state) {
          // Galat lebih dulu dari memuat: setelah pemuatan gagal, `group` tetap
          // null, jadi tanpa cabang ini layar akan terjebak di kerangka memuat.
          if (state.error != null && state.group == null) {
            return _DetailError(
              message: state.error!,
              onRetry: () => context.read<GroupDetailBloc>().add(
                const RefreshGroupDetail(),
              ),
            );
          }
          if (state.isLoading || state.group == null) {
            return const _DetailLoading();
          }

          final group = state.group!;
          final isEstafet = group.mode == KhatamGroupMode.estafet;
          final isComplete = group.isComplete;

          // Roster dengan host di depan (aturan urutan ada di entity).
          final orderedMembers = KhatamGroupMember.hostsFirst(state.members);

          // Papan giliran menyatukan [relaySlots] + halaman "Bagian terbuka"
          // (§3.20.4): porsi terbuka bisa muncul di salah satu/kedua daftar,
          // jadi pencarian tak bergantung pilihan backend. Semua aturan
          // pemilihan ("giliran hari ini", "berikutnya", "terbuka") ada di
          // entity; view tinggal memanggil.
          final board = isEstafet
              ? KhatamRelayBoard([...state.relaySlots, ...state.openRelaySlots])
              : const KhatamRelayBoard.empty();

          // Giliran pribadiku — tumpukan kartu "Giliranku" (§3.20.3 `mySlots`):
          // SEMUA giliran pemanggil yang belum tuntas + kartu yang sudah dibaca
          // selama layar ini hidup (ditahan di state), urut tanggal menaik
          // (paling lama lebih dulu) — supaya user bisa menelusuri jadwal lama
          // sampai sekarang.
          final myTurns = isEstafet
              ? state.myTurnDeckSlots
              : const <KhatamRelaySlot>[];
          // Semua kartu sudah selesai dibaca → tumpukan digantikan kartu
          // "semua giliranmu sudah dibaca" (dek hilang).
          final allMyTurnsRead = isEstafet && state.allMyTurnsRead;

          // Bilah "Bagian terbuka" dirender **100% dari §3.20.4** (halaman
          // `status=open` yang dimuat BLoC), BUKAN dari cuplikan Detail —
          // kontrak §3.20.3 tak lagi mengirim daftarnya (urutan berbeda → item
          // bisa terlewat/dobel bila dicampur). Angka badge dari `openRelayCount`.
          final railSlots = state.openRelaySlots;
          // Porsi HARI INI yang bukan giliranku — terbuka atau dipegang orang
          // lain. Tanpa ini, zona "giliran hari ini" kosong padahal ada porsi.
          final todaySlot = isEstafet ? board.todaySlotForOthers() : null;
          // Porsi terbuka hari ini yang bisa langsung diambil dari zona giliran.
          final todayOpenSlot = todaySlot != null && todaySlot.isOpenForRelay
              ? todaySlot
              : null;

          // Ambil porsi — dipakai bilah "Bagian terbuka" maupun kartu giliran
          // hari-ini yang terbuka, agar satu alur & satu pesan.
          void takeSlot(KhatamRelaySlot slot) {
            context.read<GroupDetailBloc>().add(TakeRelaySlotEvent(slot.id));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Giliran diambil. Sekarang milikmu.'),
              ),
            );
          }

          // Porsi belum selesai yang akan dibaca (hari ini ke depan, milik
          // siapa pun) — dasar deret "Giliran berikutnya" + angka "Giliran
          // sisa". Porsi terbuka tetap ikut di angka, tak ikut di deret.
          final upcomingSlots = isEstafet
              ? board.upcomingReads()
              : const <KhatamRelaySlot>[];
          final upcomingCount = upcomingSlots.length;
          final listedUpcoming = isEstafet
              ? board.listedUpcoming()
              : const <KhatamRelaySlot>[];

          // Kabar hari tersisa (netral saat target terlewat/dituntaskan).
          final daysFact = group.remainingDaysLabel;

          return Container(
            color: colors.paper,
            child: ListView(
              padding: EdgeInsets.only(
                top: MediaQuery.paddingOf(context).top + QurafySpacing.space4,
                bottom: QurafySpacing.space8,
              ),
              children: [
                // ── Zona 1: identitas grup ──────────────────────────────────
                _row(
                  _GroupHeadline(
                    group: group,
                    members: state.members,
                    leading: headerLeading,
                    // Gear di header = Privasi, bukan pengaturan grup: semua
                    // anggota perlu mengatur visibilitas kemajuannya sendiri.
                    onSettings: () => context.push(
                      '${AppRouter.khatamGroupDetailPath}/${group.id}/privacy',
                    ),
                  ),
                ),

                // ── Zona 2: jangkar halaman ─────────────────────────────────
                // Satu angka besar (persentase) memimpin; sisa ukuran grup
                // jatuh sebagai baris tenang di bawah bilah, bukan tiga angka
                // besar yang ikut berteriak.
                _row(
                  _ProgressHero(
                    percent: group.collectiveProgressPercent,
                    ayatLabel: isEstafet
                        ? '${(group.collectiveProgressPercent / 100 * 6236).round()} dari 6236 ayat'
                        : 'dari total target',
                    facts: isEstafet
                        ? [
                            '${state.openRelayCount} bagian terbuka',
                            '$upcomingCount giliran sisa',
                            daysFact,
                          ]
                        : [
                            state.bersamaAggregate == null
                                ? 'Belum ada data'
                                : '${state.bersamaAggregate!.doneCount} dari '
                                      '${state.bersamaAggregate!.totalCount} '
                                      'sudah baca',
                            daysFact,
                          ],
                  ),
                  top: QurafySpacing.space6,
                ),

                // ── Zona 3: giliranmu / kabar giliran hari ini ──────────────
                // Keadaan ditentukan `isMe` (§3.20.0), bukan `status`:
                //  (a) ada porsi HARI INI milikku → blok penuh + tombol baca
                //      (termasuk `scheduled` yang belum diambil);
                //  (b) porsi hari ini bukan milikku → kartu terbuka/anggota lain;
                //  (c) tak ada porsi hari ini untukku → kartu tenang.
                //
                // Bila grup sudah tuntas seluruhnya, kartu perayaan menggantikan
                // seluruh keadaan di atas — tak ada lagi yang perlu dikejar.
                if (isComplete)
                  _row(
                    _KhatamCompleteCard(mode: group.mode),
                    top: QurafySpacing.space8,
                  )
                // Semua kartu "Giliranku" sudah selesai dibaca (bukan berarti
                // seluruh grup tuntas): tumpukan hilang, diganti kartu ringkas.
                else if (allMyTurnsRead)
                  _row(
                    const _MyTurnsAllReadCard(),
                    top: QurafySpacing.space8,
                  )
                else if (isEstafet && myTurns.isNotEmpty)
                  _row(
                    _myTurnDeck(
                      context,
                      myTurns,
                      justCompletedSlotId: state.justCompletedSlotId,
                    ),
                    top: QurafySpacing.space8,
                  )
                // Ada porsi HARI INI yang bukan giliranku: terbuka (bisa diambil)
                // atau dipegang orang lain tapi belum berjalan. Inilah yang dulu
                // jatuh ke lubang dan membuat zona ini kosong.
                else if (isEstafet && todaySlot != null)
                  _row(
                    _TodaySlotBlock(
                      slot: todaySlot,
                      onTake: todayOpenSlot != null
                          ? () => takeSlot(todaySlot)
                          : null,
                    ),
                    top: QurafySpacing.space8,
                  )
                else if (!isEstafet && state.bersamaToday != null)
                  _row(
                    _TodayTogetherBlock(
                      today: state.bersamaToday!,
                      aggregate: state.bersamaAggregate,
                      // TODO(group-reader): mode Bersama tidak memiliki slotId
                      // (porsi harian yang sama dibaca semua anggota). Agen
                      // yang membangun GroupReadingSessionBloc perlu
                      // mendefinisikan kunci sesi untuk mode ini — sementara
                      // tombol tetap tampil tapi belum membuka pembaca.
                      onRead: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Membaca sesi Bareng belum tersambung.',
                            ),
                          ),
                        );
                      },
                    ),
                    top: QurafySpacing.space8,
                  )
                // Tak ada giliran/tujuan hari ini untukku dan tak ada yang
                // berjalan — tetap beri kartu tenang, jangan biarkan zona ini
                // kosong. Cabang Bersama penting: tanpa ini, grup Bersama yang
                // belum punya tujuan hari ini akan meninggalkan lubang di sini.
                else if (isEstafet && state.openRelayCount == 0)
                  _row(const _NoTurnTodayCard(), top: QurafySpacing.space8)
                else if (!isEstafet)
                  _row(const _NoTurnTodayCard(), top: QurafySpacing.space8),

                // ── Zona 3b: bagian terbuka untuk diambil (Estafet) ─────────
                // Selalu tampil selama ada porsi yang belum dipegang siapa pun,
                // apa pun keadaan giliranku — bagian terbuka adalah pintu masuk
                // utama untuk ikut ambil bagian. Sembuh dari percabangan di atas
                // supaya tak tergerus oleh state "giliranku sedang berjalan".
                if (isEstafet &&
                    (railSlots.isNotEmpty || state.isLoadingOpenSlots)) ...[
                  _row(
                    _SectionLabel(
                      title: 'Bagian terbuka',
                      // Jumlah = TOTAL dari server (`openRelayCount`), bukan
                      // panjang bilah yang hanya memuat sebagian (§3.20.3).
                      trailing: '${state.openRelayCount}',
                    ),
                    top: QurafySpacing.space8,
                  ),
                  _railRow(
                    _OpenSlotsRail(
                      slots: railSlots,
                      onTake: takeSlot,
                      onEndReached: () => context.read<GroupDetailBloc>().add(
                        const LoadMoreOpenRelaySlots(),
                      ),
                      isLoadingMore:
                          state.isLoadingMoreOpenSlots ||
                          state.isLoadingOpenSlots,
                    ),
                    top: QurafySpacing.space3,
                  ),
                ],

                // ── Zona 4: giliran berikutnya (Estafet) ────────────────────
                // Deret "apa yang akan dibaca berikutnya" — porsi belum selesai
                // (scheduled/running) dari hari ini ke depan, milik siapa pun
                // (termasuk giliran anggota lain), urut waktu. Porsi terbuka
                // disembunyikan (sudah tampil di bilahnya sendiri).
                if (isEstafet) ...[
                  _row(
                    _SectionLabel(
                      title: 'Giliran berikutnya',
                      trailing: listedUpcoming.isEmpty
                          ? null
                          : '${listedUpcoming.length}',
                    ),
                    top: QurafySpacing.space8,
                  ),
                  ...() {
                    final shown = listedUpcoming.take(4).toList();
                    if (shown.isEmpty) {
                      return [
                        _row(
                          _QuietNote('Belum ada giliran terjadwal.'),
                          top: QurafySpacing.space3,
                        ),
                      ];
                    }
                    return [
                      for (var i = 0; i < shown.length; i++) ...[
                        _row(
                          _UpcomingSlotRow(
                            slot: shown[i],
                            members: state.members,
                            index: i + 1,
                          ),
                          top: QurafySpacing.space1,
                        ),
                        if (i < shown.length - 1)
                          _row(
                            _Hairline(colors.edgeSoft, inset: 44.0),
                            top: QurafySpacing.space1,
                          ),
                      ],
                    ];
                  }(),
                  // Pintu masuk ke timeline lengkap — hanya bila ada porsi lebih
                  // dari yang dipratinjau, atau ada yang masih terbuka.
                  if (state.relaySlots.length > 4 || state.openRelayCount > 0)
                    _row(
                      _SeeAllRow(
                        onTap: () => context.push(
                          '${AppRouter.khatamGroupDetailPath}/${group.id}/rotation',
                        ),
                      ),
                      top: QurafySpacing.space4,
                    ),
                ],

                // ── Zona 5: anggota ─────────────────────────────────────────
                _row(
                  _SectionLabel(
                    title: 'Anggota',
                    trailing: '${state.members.length} orang',
                  ),
                  top: QurafySpacing.space8,
                ),
                for (var i = 0; i < orderedMembers.length; i++) ...[
                  // Host melihat progres seluruh anggota (tak ada yang ditutupi);
                  // anggota lain tetap tunduk pada consent masing-masing.
                  // `viewerIsHost` menurunkan host dari roster juga, sehingga
                  // tetap benar bila Detail tak menyertakan `isHost` di grup.
                  _row(
                    GroupMemberTile(
                      member: orderedMembers[i],
                      viewerIsHost: group.viewerIsHost,
                    ),
                  ),
                  if (i < orderedMembers.length - 1)
                    _row(
                      _Hairline(colors.edgeSoft, inset: 52.0),
                      top: QurafySpacing.space2,
                    ),
                ],

                // ── Zona 5b: perjalanan grup — terbuka untuk semua anggota ──
                // Bukan "pengaturan": ini cara melihat perjalanan grup, jadi
                // diberi seksi sendiri dan tidak dikunci host. Riwayat grup
                // **tidak** di sini — ia pintunya di tab "Bareng", di luar Detail.
                _row(
                  _SectionLabel(title: 'Perjalanan grup'),
                  top: QurafySpacing.space8,
                ),
                _row(
                  _SettingsRow(
                    icon: LucideIcons.chartNoAxesColumn,
                    label: 'Analitik grup',
                    subtitle: 'Kemajuan, sebaran porsi, dan kontribusi anggota',
                    onTap: () => context.push(
                      '${AppRouter.khatamGroupDetailPath}/${group.id}/'
                      '${AppRouter.khatamGroupAnalyticsSegment}',
                    ),
                  ),
                  top: QurafySpacing.space2,
                ),

                // ── Zona 6: pengaturan (host) ───────────────────────────────
                // Kelola grup & undang anggota hanya untuk host. Anggota biasa
                // tak perlu — privasi sudah punya gerbang sendiri di header.
                if (state.isHost) ...[
                  _row(
                    _SectionLabel(title: 'Pengaturan host'),
                    top: QurafySpacing.space8,
                  ),
                  _row(
                    _SettingsRow(
                      icon: LucideIcons.slidersHorizontal,
                      label: 'Kelola grup',
                      subtitle: 'Nama dan target khatam',
                      onTap: () => context.push(
                        '${AppRouter.khatamGroupDetailPath}/${group.id}/settings',
                      ),
                    ),
                    top: QurafySpacing.space2,
                  ),
                  _row(
                    _Hairline(colors.edgeSoft, inset: 32.0),
                    top: QurafySpacing.space1,
                  ),
                  _row(
                    _SettingsRow(
                      icon: LucideIcons.userPlus,
                      label: 'Undang anggota',
                      subtitle: 'Bagikan tautan agar ikut khatam',
                      onTap: () => context.push(
                        '${AppRouter.khatamGroupDetailPath}/${group.id}/invite',
                      ),
                    ),
                  ),
                ],

                // ── Gerbang keluar — berdiri sendiri, di luar daftar di atas ──
                // Bukan bagian "pengaturan": keluar itu keputusan keluar dari
                // grup, jadi diberi jarak dan label sendiri supaya tak terasa
                // seperti salah satu setelan.
                //
                // **Host tak boleh keluar.** Host satu-satunya pemilik grup —
                // jalan keluarnya adalah "Hapus permanen grup" di bawah, bukan
                // keluar begitu saja (anggota lain akan kehilangan host). Jadi
                // gerbang ini hanya untuk anggota biasa.
                if (onLeaveGroup != null && !group.isHost) ...[
                  _row(_Hairline(colors.edgeSoft), top: QurafySpacing.space6),
                  _row(
                    _SettingsRow(
                      icon: LucideIcons.logOut,
                      label: 'Keluar grup',
                      subtitle: 'Berhenti ikut grup ini',
                      onTap: () => _confirmLeave(context),
                    ),
                    top: QurafySpacing.space4,
                  ),
                ],

                // ── Zona berbahaya (host) — hapus permanen, dipisah tegas ─────
                // Aksi tak bisa dibatalkan: hanya host yang melihatnya, dan
                // diletakkan paling bawah dengan jarak lebih lebar supaya tak
                // pernah tertukar dengan "Keluar grup" di atasnya.
                if (group.isHost) ...[
                  _row(_Hairline(colors.edgeSoft), top: QurafySpacing.space6),
                  _row(
                    _SettingsRow(
                      icon: LucideIcons.trash2,
                      label: 'Hapus permanen grup',
                      subtitle: 'Menghapus grup untuk semua anggota',
                      danger: true,
                      onTap: () => _confirmDelete(context, group.name),
                    ),
                    top: QurafySpacing.space4,
                  ),
                ],

                if (group.isArchived) ...[
                  _row(_Hairline(colors.edgeSoft), top: QurafySpacing.space4),
                  _row(
                    _ArchivedNote(
                      onRestore: () {
                        context.read<GroupDetailBloc>().add(
                          const RestoreGroup(),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Grup dipulihkan dan kembali aktif.'),
                          ),
                        );
                      },
                    ),
                    top: QurafySpacing.space4,
                  ),
                ],

                _row(
                  Center(
                    child: Text(
                      'Kemajuan dibagi tanpa peringkat',
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  top: QurafySpacing.space8,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Gutter kiri–kanan halaman. Sedikit lebih lega dari `space4` supaya
  /// konten tidak menempel ke tepi layar.
  static const double _gutter = QurafySpacing.space5;

  Widget _row(Widget child, {double top = 0}) => Padding(
    padding: EdgeInsets.fromLTRB(_gutter, top, _gutter, 0),
    child: child,
  );

  /// Baris untuk bilah geser horizontal: tanpa gutter di kiri–kanan supaya
  /// kartu bisa mengintip ke tepi layar; gutter dipasang sebagai padding di
  /// dalam daftar, bukan memotong bilahnya.
  Widget _railRow(Widget child, {double top = 0}) => Padding(
    padding: EdgeInsets.only(top: top),
    child: child,
  );

  Future<void> _confirmLeave(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors = dialogContext.colors;
        final typography = dialogContext.typography;
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          ),
          title: Text(
            'Keluar dari grup ini?',
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 17.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            'Kamu bisa bergabung lagi lewat tautan undangan baru. Kemajuan yang sudah tercatat tetap tersimpan untukmu.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Batal',
                style: typography.label.copyWith(
                  color: colors.body,
                  fontWeight: FontWeight.w500,
                  fontSize: 14.0,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Keluar',
                style: typography.label.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.0,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed == true) onLeaveGroup?.call();
  }

  /// Konfirmasi hapus permanen: pengguna **wajib mengetik "hapus"** agar tombol
  /// konfirmasi aktif. Gerbang mengetik dipilih karena aksi ini tak bisa
  /// dibatalkan dan menghapus grup untuk semua anggota — bukan sekadar keluar.
  ///
  /// Setelah dikonfirmasi, aksi dikirim ke `GroupDetailBloc`; snackbar dan
  /// navigasi keluar ditangani `BlocListener` saat state `deleted` tiba.
  Future<void> _confirmDelete(BuildContext context, String groupName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _DeleteGroupDialog(groupName: groupName),
    );

    if (confirmed != true || !context.mounted) return;
    context.read<GroupDetailBloc>().add(const DeleteGroup());
  }
}

/// Dialog konfirmasi hapus grup dengan gerbang mengetik "hapus".
class _DeleteGroupDialog extends StatefulWidget {
  final String groupName;

  const _DeleteGroupDialog({required this.groupName});

  @override
  State<_DeleteGroupDialog> createState() => _DeleteGroupDialogState();
}

class _DeleteGroupDialogState extends State<_DeleteGroupDialog> {
  final TextEditingController _controller = TextEditingController();

  /// Kata kunci yang harus diketik persis (tanpa peduli huruf besar/kecil).
  static const String _keyword = 'hapus';

  bool get _canConfirm => _controller.text.trim().toLowerCase() == _keyword;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    const destructiveColor = Color(0xFFEF4444);

    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
      title: Text(
        'Hapus grup permanen?',
        style: typography.heading.copyWith(
          color: colors.ink,
          fontSize: 17.0,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Grup "${widget.groupName}" akan dihapus untuk semua anggota. '
            'Tindakan ini tidak bisa dibatalkan.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text.rich(
            TextSpan(
              text: 'Ketik ',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
              ),
              children: [
                TextSpan(
                  text: _keyword,
                  style: typography.caption.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const TextSpan(text: ' untuk mengonfirmasi.'),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          TextField(
            controller: _controller,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_canConfirm) Navigator.of(context).pop(true);
            },
            style: typography.body.copyWith(color: colors.ink, fontSize: 14.0),
            decoration: InputDecoration(
              isDense: true,
              hintText: _keyword,
              hintStyle: typography.body.copyWith(
                color: colors.faint,
                fontSize: 14.0,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
                vertical: QurafySpacing.space3,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(color: colors.edge, width: 1.0),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(color: colors.edge, width: 1.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(
                  color: _canConfirm ? destructiveColor : colors.accent,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            'Batal',
            style: typography.label.copyWith(
              color: colors.body,
              fontWeight: FontWeight.w500,
              fontSize: 14.0,
            ),
          ),
        ),
        TextButton(
          // Aktif hanya setelah kata kunci diketik tepat.
          onPressed: _canConfirm ? () => Navigator.of(context).pop(true) : null,
          child: Text(
            'Hapus permanen',
            style: typography.label.copyWith(
              color: _canConfirm ? destructiveColor : colors.faint,
              fontWeight: FontWeight.w600,
              fontSize: 14.0,
            ),
          ),
        ),
      ],
    );
  }
}

/// Garis pemisah tipis, meniru pemisah Khatam Plan.
class _Hairline extends StatelessWidget {
  final Color color;

  /// Jarak dari kiri (mis. sejajar dengan teks setelah avatar).
  final double inset;

  const _Hairline(this.color, {this.inset = 0});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: inset),
      child: Container(height: 1.0, color: color),
    );
  }
}

/// Header grup: nama, meta, avatar bertumpuk, tombol pengaturan.
class _GroupHeadline extends StatelessWidget {
  final KhatamGroup group;
  final List<KhatamGroupMember> members;
  final Widget? leading;
  final VoidCallback onSettings;

  const _GroupHeadline({
    required this.group,
    required this.members,
    required this.onSettings,
    this.leading,
  });

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agt',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final targetLabel =
        '${group.targetDate.day} ${_months[group.targetDate.month - 1]} ${group.targetDate.year}';
    final isComplete = group.collectiveProgressPercent >= 100;
    final modeLabel = group.mode == KhatamGroupMode.estafet
        ? 'Estafet'
        : 'Khatam bersama';
    // Nada meta netral: "sudah tuntas" saat 100%, "lewat target" saat tanggal
    // target sudah lewat tanpa tuntas — bukan "terlambat"/"gagal" (docs §2).
    final stateSuffix = isComplete
        ? ' · sudah tuntas'
        : (group.daysRemaining == 0 ? ' · lewat target' : '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leading != null) ...[
          leading!,
          const SizedBox(height: QurafySpacing.space3),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tanpa label uppercase di kertas terang (DESIGN.md): nama
                  // grup memimpin secukupnya; bobotnya sedang agar tidak
                  // bersaing dengan angka kemajuan di bawahnya.
                  Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontSize: 18.0,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Row(
                    children: [
                      Icon(
                        group.mode == KhatamGroupMode.estafet
                            ? LucideIcons.repeat2
                            : LucideIcons.usersRound,
                        size: 14.0,
                        color: colors.muted,
                      ),
                      const SizedBox(width: 6.0),
                      Flexible(
                        child: Text(
                          '$modeLabel · target $targetLabel$stateSuffix',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            _FlatIconButton(icon: LucideIcons.settings2, onTap: onSettings),
          ],
        ),
        const SizedBox(height: QurafySpacing.space4),
        _MemberStrip(members: members, total: group.memberCount),
      ],
    );
  }
}

/// Tumpukan avatar bulat + jumlah anggota.
///
/// Memakai langkah tumpukan dan badge **+N** yang sama seperti ruang tunggu,
/// supaya deret anggota terasa satu keluarga di seluruh alur Khatam.
class _MemberStrip extends StatelessWidget {
  final List<KhatamGroupMember> members;
  final int total;

  const _MemberStrip({required this.members, required this.total});

  /// Jumlah avatar yang tampil sebelum diringkas jadi badge **+N**.
  static const int _maxVisible = 5;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    const size = 34.0;
    const overlap = 18.0;

    final visible = members.take(_maxVisible).toList();
    final hidden = total - visible.length;
    final stackCount = visible.length + (hidden > 0 ? 1 : 0);
    final width = stackCount == 0 ? 0.0 : overlap * (stackCount - 1) + size;

    return Row(
      children: [
        if (visible.isNotEmpty) ...[
          SizedBox(
            width: width,
            height: size,
            child: Stack(
              children: [
                for (var i = 0; i < visible.length; i++)
                  Positioned(
                    left: i * overlap,
                    child: GroupMemberAvatar(
                      member: visible[i],
                      size: size,
                      showRing: true,
                      ringColor: colors.paper,
                    ),
                  ),
                if (hidden > 0)
                  Positioned(
                    left: visible.length * overlap,
                    child: GroupMoreBadge(
                      count: hidden,
                      size: size,
                      ringColor: colors.paper,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
        ],
        Text(
          '$total anggota',
          style: typography.caption.copyWith(
            color: colors.muted,
            fontWeight: FontWeight.w500,
            fontSize: 13.0,
          ),
        ),
      ],
    );
  }
}

/// Tombol ikon polos — tanpa kotak putih, hanya ikon di atas kanvas.
class _FlatIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _FlatIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        // Target sentuh 44px (R-03/R-32): nyaman di layar kecil.
        child: SizedBox(
          width: 44.0,
          height: 44.0,
          child: Icon(icon, size: 20.0, color: colors.body),
        ),
      ),
    );
  }
}

/// Jangkar dashboard: satu angka persentase besar + bilah, lalu deret fakta
/// tenang di bawahnya.
///
/// Sengaja hanya **satu** angka besar di seluruh halaman. Fakta lain (porsi
/// terbuka, giliran sisa, sisa hari) turun jadi teks 13px dalam satu baris
/// bertitik pemisah, supaya tidak ada tiga angka yang saling berteriak.
class _ProgressHero extends StatelessWidget {
  final int percent;
  final String ayatLabel;
  final List<String> facts;

  const _ProgressHero({
    required this.percent,
    required this.ayatLabel,
    required this.facts,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '$percent%',
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w700,
                fontSize: 40.0,
                height: 1.0,
                letterSpacing: -1.5,
              ),
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Text(
                ayatLabel,
                style: typography.body.copyWith(
                  color: colors.faint,
                  fontSize: 13.0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14.0),
        ClipRRect(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
          child: LinearProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0),
            minHeight: 8.0,
            backgroundColor: colors.edgeSoft,
            valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
          ),
        ),
        if (facts.isNotEmpty) ...[
          const SizedBox(height: 12.0),
          Text(
            facts.join('  ·  '),
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// Blok "Giliranmu hari ini" (mode Estafet): tugas bacaanmu sendiri, dengan
/// aksi baca di dalamnya.
class _MyTurnBlock extends StatelessWidget {
  final KhatamRelaySlot slot;
  final VoidCallback onRead;

  const _MyTurnBlock({required this.slot, required this.onRead});

  @override
  Widget build(BuildContext context) {
    // Semua keadaan diambil dari entity porsi — view tak menyimpulkan sendiri.
    final isDone = slot.isDone;
    final isRunning = slot.isRunning;
    final isMissed = slot.isMissed;
    final isScheduled = slot.isScheduled;
    final isToday = slot.isToday();
    final isTomorrow = slot.isTomorrow();

    // Label status menyebut keadaan sebenarnya — jangan mengaku "berjalan"
    // padahal porsi masih terjadwal, atau sebaliknya.
    final String label;
    if (isDone) {
      label = 'Selesai hari ini · Alhamdulillah';
    } else if (isRunning) {
      label = 'Giliranmu berjalan';
    } else if (isMissed) {
      label = 'Terlewat — giliranmu';
    } else if (isToday) {
      label = 'Giliranmu hari ini';
    } else if (isTomorrow) {
      label = 'Giliranmu besok';
    } else {
      label = 'Giliranmu · Hari ${slot.dayNumber}';
    }

    // Jam baca diangkat ke badge kanan atas — informasi paling dicari saat
    // giliran berjalan — sehingga baris meta cukup memuat rincian bacaan.
    final startTime = slot.timeRange.split('–').first.trim();
    final endTime = slot.timeRange.split('–').last.trim();
    final meta = _slotMetaLine(slot, '');

    // Porsi ini MILIKKU, jadi selalu bisa dibaca — terlepas dari `timeRange`
    // yang hanyalah perkiraan. "Menyembunyikan tombol baca di luar timeRange
    // adalah bug" (§3.20.0). Label tombol berasal dari entity.
    final buttonLabel = slot.readActionLabel;

    // Bobot kartu: berjalan atau giliran hari ini = aktif; masih scheduled dan
    // bukan hari ini = biasa (tetap tanpa gerbang).
    final isActive = (isRunning || (isScheduled && isToday)) && !isDone;
    final tone = isActive ? _BlockTone.active : _BlockTone.plain;

    // Semua kartu gelap, jadi teks selalu memakai tinta terang.
    const onDark = true;
    final accent = isDone || isMissed
        ? Colors.white.withValues(alpha: 0.6)
        : Colors.white.withValues(alpha: 0.9);

    return _BlockCard(
      tone: tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: status di kiri, jam (perkiraan) di kanan. ───────────
          Row(
            children: [
              Expanded(
                child: _Overline(
                  label: label,
                  showDone: isDone,
                  color: accent,
                  pulse: isActive,
                  onDark: onDark,
                ),
              ),
              // Badge jam adalah **perkiraan urutan**, bukan jadwal mengikat —
              // diberi awalan "±" agar tak terbaca sebagai gerbang waktu.
              if (!isDone && !isMissed) ...[
                const SizedBox(width: 8.0),
                _TimeBadge(
                  label: '± $startTime–$endTime',
                  isActive: isActive,
                  onDark: onDark,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12.0),

          // ── Bacaan: rentang ayat (Latin) di kiri, nama surah Arab di kanan —
          // satu baris berbasis baseline, sama seperti kartu di beranda. ──
          _VerseRangeRow(
            range: slot.verseRange,
            surah: slot.start?.surah,
            onDark: onDark,
          ),

          // ── Rincian bacaan: hal · juz · ayat (jam sudah di badge). ─────
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 14.0),
            _MetaLine(parts: meta, onDark: onDark),
          ],

          // ── Perkiraan giliran + tenggat mengikat. ───────────────────────
          // `timeRange` = perkiraan urutan; yang mengikat adalah `date`
          // (selesai sebelum 24:00 hari itu).
          const SizedBox(height: 10.0),
          _MetaLine(
            parts: [
              'Perkiraan giliran $startTime–$endTime',
              'Selesai sebelum 24:00 · ${formatShortDate(slot.date)}',
            ],
            onDark: onDark,
          ),

          const SizedBox(height: 16.0),
          _ReadButton(
            label: buttonLabel,
            isDone: isDone,
            onRead: onRead,
            onDark: onDark,
          ),
        ],
      ),
    );
  }
}

/// Kartu zona "giliran hari ini" ketika porsi hari ini **bukan** giliranku.
///
/// Menutup celah lama: porsi terjadwal hari ini yang belum dipegang (terbuka)
/// atau dipegang orang lain tapi belum berjalan dulu jatuh ke lubang, sehingga
/// zona ini kosong padahal ada porsi hari ini. Dua rupa:
///  - **Terbuka** ([onTake] tidak `null`) → ajakan mengambil, tombol "Ambil".
///  - **Dipegang orang lain** → kabar tenang, hormati nama/kesembunyiannya.
class _TodaySlotBlock extends StatelessWidget {
  final KhatamRelaySlot slot;

  /// Aksi ambil; `null` bila porsi bukan milik bersama (sudah ada pemegangnya).
  final VoidCallback? onTake;

  const _TodaySlotBlock({required this.slot, this.onTake});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final startTime = slot.timeRange.split('–').first.trim();
    final endTime = slot.timeRange.split('–').last.trim();
    final isOpen = onTake != null;
    final holder = slot.isHidden ? 'Anggota lain' : slot.holderLabel;

    final label = isOpen ? 'Bagian terbuka hari ini' : 'Sedang giliran $holder';

    return _BlockCard(
      tone: _BlockTone.plain,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Overline(
            label: label,
            showDone: false,
            color: colors.accent,
            accentDot: isOpen,
            pulse: isOpen,
            onDark: true,
          ),
          const SizedBox(height: 12.0),
          _VerseRangeRow(
            range: slot.verseRange,
            surah: slot.start?.surah,
            endSurah: slot.end?.surah,
            onDark: true,
          ),
          const SizedBox(height: 12.0),
          _MetaLine(parts: ['$startTime–$endTime'], onDark: true),
          const SizedBox(height: 16.0),
          if (isOpen)
            _ReadButton(
              label: 'Ambil giliran ini',
              isDone: false,
              onRead: onTake!,
              onDark: true,
            )
          else
            Text(
              'Porsi ini sedang dikerjakan anggota lain. Giliranmu menyusul — '
              'lihat daftar giliran berikutnya di bawah.',
              style: typography.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
        ],
      ),
    );
  }
}

/// Bilah geser berisi bagian-bagian yang belum dipegang siapa pun.
///
/// Sengaja bukan satu kartu besar: daftar bagian yang bisa diambil lebih enak
/// dilirik sebagai deret kartu kecil yang bisa digeser, lalu diketuk salah
/// satunya untuk mengambil. Tinggi tetap supaya semua kartu sejajar.
///
/// Saat digeser sampai ujung kanan, [onEndReached] dipanggil untuk memuat
/// halaman porsi terbuka berikutnya (`GET /relay-slots?status=open`, §3.20.4);
/// [isLoadingMore] menampilkan kartu spinner di ujung.
class _OpenSlotsRail extends StatefulWidget {
  final List<KhatamRelaySlot> slots;
  final void Function(KhatamRelaySlot slot) onTake;
  final VoidCallback onEndReached;
  final bool isLoadingMore;

  const _OpenSlotsRail({
    required this.slots,
    required this.onTake,
    required this.onEndReached,
    this.isLoadingMore = false,
  });

  @override
  State<_OpenSlotsRail> createState() => _OpenSlotsRailState();
}

class _OpenSlotsRailState extends State<_OpenSlotsRail> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    // Ambang: picu saat tersisa kurang dari satu kartu menuju ujung kanan.
    if (position.pixels >= position.maxScrollExtent - 80) {
      widget.onEndReached();
    }
  }

  @override
  Widget build(BuildContext context) {
    final showSpinner = widget.isLoadingMore;
    final itemCount = widget.slots.length + (showSpinner ? 1 : 0);

    return SizedBox(
      // Tinggi tetap: label + rentang ayat + baris meta/tombol, dengan sedikit
      // ruang sengaja. Semua kartu jadi sejajar tinggi.
      height: 134.0,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        // Gutter dipasang di dalam bilah supaya kartu sejajar dengan konten
        // lain, tapi tetap bisa mengintip ke tepi saat digeser.
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space5),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(width: QurafySpacing.space3),
        itemBuilder: (context, i) {
          if (i >= widget.slots.length) {
            return const _OpenSlotsLoadingCard();
          }
          final slot = widget.slots[i];
          return _OpenSlotCard(slot: slot, onTake: () => widget.onTake(slot));
        },
      ),
    );
  }
}

/// Kartu penanda di ujung bilah "Bagian terbuka" saat halaman berikutnya sedang
/// dimuat — menjaga tinggi bilah tetap sama dengan kartu biasa.
class _OpenSlotsLoadingCard extends StatelessWidget {
  const _OpenSlotsLoadingCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: 96.0,
      child: Center(
        child: SizedBox(
          width: 22.0,
          height: 22.0,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: colors.accent,
          ),
        ),
      ),
    );
  }
}

/// Satu kartu di bilah "Bagian terbuka": kartu **terang** yang lebar dan datar —
/// isi mengalir mendatar, bukan bertumpuk seperti kotak kecil.
///
/// Susunannya:
///   • baris atas   : "Bagian N · tanggal · jam"
///   • baris tengah : rentang ayat (kiri) + nama surah Arab (kanan)
///   • baris bawah  : meta halaman/juz/ayat (kiri) + tombol "Ambil" (kanan)
///
/// Sengaja bukan kartu gelap besar: deretan pilihan tak perlu menumpuk jadi blok
/// hitam; permukaan terang menjaga layar tetap ringan.
class _OpenSlotCard extends StatelessWidget {
  final KhatamRelaySlot slot;
  final VoidCallback onTake;

  const _OpenSlotCard({required this.slot, required this.onTake});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final startTime = slot.timeRange.split('–').first.trim();
    final endTime = slot.timeRange.split('–').last.trim();
    final meta = _slotMetaLine(slot, '');

    return SizedBox(
      // Lebar pas: cukup untuk rentang ayat + Arab berbaris, tapi tak selebar
      // layar — supaya kartu berikutnya tetap mengintip sebagai isyarat geser.
      width: 300.0,
      child: _BlockCard(
        tone: _BlockTone.light,
        dense: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          // Isi kartu mengisi tinggi penuh bilah: label + rentang ayat menempel
          // atas, baris meta/tombol menempel bawah. Sisa ruang jadi jarak yang
          // disengaja, bukan lubang menganga di bawah tombol.
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Baris atas: bagian ke berapa, tanggal, dan jamnya.
                Text(
                  'Bagian ${slot.dayNumber} · '
                  '${formatShortDate(slot.date)} · '
                  '$startTime–$endTime',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 11.0,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 7.0),
                // Baris tengah: rentang ayat (Latin) di kiri, nama surah Arab di
                // kanan. Rentang boleh melipat ke 2 baris — bagian yang melintasi
                // dua surah (mis. "Al-Baqarah 280 – Ali Imran 20") tetap utuh,
                // dan dua nama Arabnya tampil berdampingan.
                _VerseRangeRow(
                  range: slot.verseRange,
                  surah: slot.start?.surah,
                  endSurah: slot.end?.surah,
                  compact: true,
                ),
              ],
            ),
            // Baris bawah: meta di kiri, tombol ambil di kanan.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    meta.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.0,
                    ),
                  ),
                ),
                const SizedBox(width: 10.0),
                SizedBox(
                  height: 30.0,
                  child: OutlinedButton(
                    onPressed: onTake,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 14.0),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      side: BorderSide(
                        color: colors.accent.withValues(alpha: 0.55),
                        width: 1.0,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusLg,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.hand, size: 13.0),
                        const SizedBox(width: 5.0),
                        Text(
                          'Ambil',
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            color: colors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

///
/// Sejajar [_MyTurnBlock] dan sama-sama datar; pembedanya agregat "M dari N
/// anggota" alih-alih pemegang porsi.
class _TodayTogetherBlock extends StatelessWidget {
  final KhatamBersamaToday today;
  final KhatamBersamaAggregate? aggregate;
  final VoidCallback onRead;

  const _TodayTogetherBlock({
    required this.today,
    required this.aggregate,
    required this.onRead,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = today.isDone;
    final accent = isDone
        ? Colors.white.withValues(alpha: 0.6)
        : Colors.white.withValues(alpha: 0.9);

    final meta = _bersamaMetaLine(today, aggregate);

    return _BlockCard(
      tone: _BlockTone.plain,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Overline(
            label: isDone ? 'Sudah kamu baca' : 'Bacaan hari ini',
            showDone: isDone,
            color: accent,
            onDark: true,
          ),
          const SizedBox(height: 12.0),
          _VerseRangeRow(
            range: today.verseRange,
            surah: today.startSurah,
            onDark: true,
          ),
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 12.0),
            _MetaLine(parts: meta, onDark: true),
          ],
          const SizedBox(height: 16.0),
          _ReadButton(
            label: 'Lanjut baca',
            isDone: isDone,
            onRead: onRead,
            onDark: true,
          ),
        ],
      ),
    );
  }
}

/// Kartu tenang saat hari ini tak ada giliran untukku dan tak ada yang
/// berjalan. Bentuknya sama dengan kartu bagian lain — supaya zona ini tidak
/// terasa kosong, sekadar menyampaikan "tidak ada yang perlu kamu baca".
class _NoTurnTodayCard extends StatelessWidget {
  const _NoTurnTodayCard();

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return _BlockCard(
      tone: _BlockTone.plain,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.coffee,
            size: 18.0,
            color: Colors.white.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tak ada giliran hari ini',
                  style: typography.body.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  'Tidak ada yang perlu kamu baca sekarang. Giliran berikutnya '
                  'ada di daftar di bawah.',
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu perayaan saat seluruh bacaan grup sudah tuntas (khatam berhasil).
///
/// Menggantikan Zona 3: tak ada giliran yang perlu dikejar lagi. Nada positif,
/// tanpa menyebut siapa yang lambat — sekadar mengakui bahwa grup sudah sampai
/// (docs §2.1: tanpa peringkat, tanpa penunggak).
class _KhatamCompleteCard extends StatelessWidget {
  final KhatamGroupMode mode;

  const _KhatamCompleteCard({required this.mode});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    final isEstafet = mode == KhatamGroupMode.estafet;
    final title = isEstafet ? 'Khatam berhasil!' : 'Khatam bersama selesai!';
    final body = isEstafet
        ? 'Seluruh porsi grup ini sudah tuntas dibaca. Alhamdulillah — tak ada '
              'yang perlu dikejar lagi.'
        : 'Seluruh anggota sudah menuntaskan bacaan bersama. Alhamdulillah — '
              'tak ada yang perlu dikejar lagi.';

    return _BlockCard(
      tone: _BlockTone.active,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Overline(
            label: 'Grup tuntas',
            showDone: true,
            color: Colors.white,
            onDark: true,
          ),
          const SizedBox(height: 12.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                LucideIcons.partyPopper,
                size: 20.0,
                color: Colors.white,
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  title,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10.0),
          Text(
            body,
            style: typography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu pengganti tumpukan "Giliranku" saat **semua** kartu sudah selesai
/// dibaca (semuanya `done`). Menggantikan [MyTurnDeck] sepenuhnya — bukan
/// menambah di bawahnya.
class _MyTurnsAllReadCard extends StatelessWidget {
  const _MyTurnsAllReadCard();

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return _BlockCard(
      tone: _BlockTone.active,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Overline(
            label: 'Giliranku tuntas',
            showDone: true,
            color: Colors.white,
            onDark: true,
          ),
          const SizedBox(height: 12.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                LucideIcons.checkCheck,
                size: 20.0,
                color: Colors.white,
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  'Semua giliranmu sudah dibaca',
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10.0),
          Text(
            'Tak ada giliranmu yang tersisa untuk hari ini. Alhamdulillah — '
            'kamu bisa menenangkan hati sampai giliran berikutnya datang.',
            style: typography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris meta tenang untuk satu giliran: halaman, juz, jumlah ayat, lalu jam.
/// Nama surah **tidak** di sini — Arabnya tampil sebagai tipografi tersendiri,
/// latinnnya sudah menjadi bagian rentang ayat. Bagian kosong cukup dilewati.
List<String> _slotMetaLine(KhatamRelaySlot slot, String time) {
  final parts = <String>[];
  final startPage = slot.start?.page;
  final endPage = slot.end?.page;
  if (startPage != null) {
    parts.add(
      endPage != null && endPage != startPage
          ? 'Hal. $startPage–$endPage'
          : 'Hal. $startPage',
    );
  }
  final startJuz = slot.start?.juz;
  if (startJuz != null) parts.add('Juz $startJuz');
  if (slot.verseCount != null) parts.add('${slot.verseCount} ayat');
  if (time.isNotEmpty) parts.add(time);
  return parts;
}

/// Baris meta tenang untuk tujuan mode Bersama.
List<String> _bersamaMetaLine(
  KhatamBersamaToday today,
  KhatamBersamaAggregate? aggregate,
) {
  final parts = <String>[];
  if (today.startPage != null) {
    parts.add(
      today.endPage != null && today.endPage != today.startPage
          ? 'Hal. ${today.startPage}–${today.endPage}'
          : 'Hal. ${today.startPage}',
    );
  }
  if (today.startJuz != null) parts.add('Juz ${today.startJuz}');
  if (today.verseCount != null) parts.add('${today.verseCount} ayat');
  if (aggregate != null) {
    parts.add('${aggregate.doneCount}/${aggregate.totalCount} anggota');
  }
  return parts;
}

/// Nama surah Arab dari nomor surah, bila valid.
String? _surahArabicOf(int? surah) {
  if (surah == null || surah < 1 || surah > quranSurahs.length) return null;
  return quranSurahs[surah - 1].arabicName;
}

/// Overline status kecil: titik/centang warna + label tenang. Menandai
/// konteks blok tanpa huruf besar semua dan tanpa kotak pil.
class _Overline extends StatelessWidget {
  final String label;
  final bool showDone;
  final Color color;

  /// Titik berdenyut pelan — dipakai saat porsi sedang dibaca orang lain, agar
  /// mata tahu ada yang berlangsung sekarang. Tidak dipakai di tempat lain.
  final bool pulse;

  /// Bila `true`, label memakai tinta terang — untuk kartu gelap bergradasi.
  final bool onDark;

  /// Bila `true`, titik memakai [color] apa pun latarnya. Dipakai titik kedip
  /// "sedang giliran orang lain" yang sengaja hijau di atas kartu gelap —
  /// hijau menandakan "ada aktivitas", bukan sekadar teks status.
  final bool accentDot;

  const _Overline({
    required this.label,
    required this.showDone,
    required this.color,
    this.pulse = false,
    this.onDark = false,
    this.accentDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final dotColor = (onDark && !accentDot) ? Colors.white : color;
    final labelColor = onDark
        ? Colors.white.withValues(alpha: 0.85)
        : colors.muted;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDone)
          Icon(
            // Bulat terisi centang — bahasa "selesai" yang sama dengan kartu
            // jadwal di beranda (checkCircle2), bukan centang telanjang.
            LucideIcons.checkCircle2,
            size: 14.0,
            // Hijau aksen apa pun latarnya — penanda "selesai" satu bahasa warna
            // di seluruh kartu, terang maupun gelap.
            color: colors.accent,
          )
        else if (pulse)
          _PulseDot(color: dotColor)
        else
          Container(
            width: 6.0,
            height: 6.0,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        const SizedBox(width: 7.0),
        // `Flexible` + ellipsis: label boleh memendek saat ruang sempit (mis.
        // di kartu sempit dengan badge jam di sebelahnya), bukan meluber.
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: labelColor,
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Titik status yang berdenyut pelan — penanda "sedang berlangsung".
///
/// Menghormati reduce-motion: bila animasi sistem dimatikan, titik tampil
/// tenang tanpa gerak, bukan berkedip terus.
class _PulseDot extends StatefulWidget {
  final Color color;

  const _PulseDot({required this.color});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _controller.stop();
      _controller.value = 1.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      // Denyut halus antara 35% dan penuh — cukup terasa, tidak berisik.
      opacity: Tween<double>(
        begin: 0.35,
        end: 1.0,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Container(
        width: 7.0,
        height: 7.0,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}

/// Satu baris meta: bagian dipisah titik tengah tebal tipis, teks tenang.
class _MetaLine extends StatelessWidget {
  final List<String> parts;
  final bool onDark;

  const _MetaLine({required this.parts, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Text(
      parts.join(' · '),
      style: typography.body.copyWith(
        color: onDark ? Colors.white.withValues(alpha: 0.72) : colors.muted,
        fontSize: 13.0,
        height: 1.4,
      ),
    );
  }
}

/// Gaya wadah untuk satu blok giliran di layar Detail.
///
/// Blok giliran utama tampil sebagai **kartu gelap bergradasi** — sama seperti
/// kartu target di beranda. `light` disediakan untuk kartu kecil di bilah
/// "Bagian terbuka": kartu terang biasa, bukan gradasi gelap, supaya deretan
/// pilihan tidak menumpuk jadi blok hitam yang berat.
enum _BlockTone { active, plain, light }

/// Wadah kartu untuk blok giliran: gradasi gelap diagonal `planSurfaceStart` →
/// `planSurfaceEnd`, sejalan `QfPlanSurface` dan kartu target di beranda.
/// Tone `light` memakai permukaan terang dengan garis tepi tipis.
///
/// [dense] memakai padding lebih rapat — untuk kartu mungil di bilah geser.
class _BlockCard extends StatelessWidget {
  final _BlockTone tone;
  final Widget child;
  final bool dense;

  const _BlockCard({
    required this.tone,
    required this.child,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    final isLight = tone == _BlockTone.light;
    final pad = dense ? QurafySpacing.space3 : QurafySpacing.space4;

    if (isLight) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(_blockRadius),
          border: Border.all(color: colors.edge, width: 1),
        ),
        child: child,
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_blockRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
        ),
        border: Border.all(color: colors.planSurfaceBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.16),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Radius seluruh kartu blok giliran — sama dengan permukaan rencana.
const double _blockRadius = 20.0;

/// Satu baris bacaan: rentang ayat (Latin) di kiri, nama surah Arab di kanan —
/// sejajar pada baseline, sama persis seperti kartu target di beranda.
///
/// Nama surah Arab disajikan sebagai tipografi Arab sungguhan (font khusus +
/// arah kanan-ke-kiri), bukan sekadar teks latin berbaur. Bila nomor surah tak
/// dikenal, hanya rentang ayat yang tampil.
///
/// Untuk bagian yang **melintasi dua surah** (`Al-Baqarah 281 – Ali Imran 20`),
/// dua nama Arab ditumpuk **dua baris** di kanan — surah awal di atas, surah
/// akhir di bawah — supaya keduanya terbaca utuh tanpa tercekik ellipsis.
class _VerseRangeRow extends StatelessWidget {
  final String range;
  final int? surah;

  /// Nomor surah akhir. Berbeda dari [surah] berarti bagian lintas surah.
  final int? endSurah;

  /// Bila `true`, teks memakai tinta terang — untuk kartu gelap bergradasi.
  final bool onDark;

  /// Ukuran dipadatkan — untuk kartu sempit di bilah "Bagian terbuka".
  final bool compact;

  const _VerseRangeRow({
    required this.range,
    required this.surah,
    this.endSurah,
    this.onDark = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    final name = _surahArabicOf(surah);
    // Nama Arab kedua hanya bila bagian benar-benar melintasi dua surah.
    final endName = endSurah != null && endSurah != surah
        ? _surahArabicOf(endSurah)
        : null;
    final titleColor = onDark ? Colors.white : context.colors.ink;
    final latinSize = compact ? 17.0 : 22.0;
    final arabicSize = compact ? 19.0 : 24.0;
    final arabicColor = onDark
        ? Colors.white.withValues(alpha: 0.85)
        : context.colors.body;
    final arabicStyle = typography.arabic.copyWith(
      color: arabicColor,
      fontSize: arabicSize,
      fontWeight: FontWeight.w600,
    );

    final isCrossSurah = endName != null && endName.isNotEmpty;

    return Row(
      // Baseline sejajar hanya saat satu nama (Text punya baseline). Lintas
      // surah memakai Column yang tak punya baseline — pakai `end` agar dua
      // nama menempel rapi ke dasar baris.
      crossAxisAlignment: isCrossSurah
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        // Teks Indonesia mengisi seluruh sisa ruang (Expanded tight): ia yang
        // melebar, bukan Arab — jadi teks Indonesia tidak tercekik dan Arab
        // tetap dapat lebar alaminya lalu mentok ke tepi kanan.
        //
        // Dua baris selalu: rentang lintas surah ("Al-Baqarah 281 – Ali Imran
        // 20") utuh tanpa dipotong ellipsis satu baris.
        Expanded(
          child: Text(
            range,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: typography.heading.copyWith(
              color: titleColor,
              fontWeight: FontWeight.w700,
              fontSize: latinSize,
              height: compact ? 1.25 : 1.2,
              letterSpacing: compact ? -0.2 : -0.3,
            ),
          ),
        ),
        if (name != null && name.isNotEmpty) ...[
          SizedBox(width: compact ? 8.0 : 10.0),
          // Arab: lebar alami, menempel di ujung kanan baris. Lintas surah
          // ditumpuk dua baris (awal di atas, akhir di bawah) agar kedua nama
          // terbaca utuh — bukan dijejalkan satu baris lalu kena ellipsis.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.42,
            ),
            child: isCrossSurah
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        name,
                        textDirection: TextDirection.rtl,
                        style: arabicStyle,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                      Text(
                        endName,
                        textDirection: TextDirection.rtl,
                        style: arabicStyle,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                    ],
                  )
                : Text(
                    name,
                    textDirection: TextDirection.rtl,
                    style: arabicStyle,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                  ),
          ),
        ],
      ],
    );
  }
}

/// Badge jam baca pada kartu giliran: jam mulai–selesai dalam satu pil kecil.
///
/// Saat giliran sedang berjalan, badge diberi latar aksen lembut agar menonjol
/// sebagai "buka sekarang"; sebelum/sesudahnya tampil tenang.
class _TimeBadge extends StatelessWidget {
  final String label;
  final bool isActive;

  /// Bila `true`, badge memakai tinta terang di atas kaca gelap.
  final bool onDark;

  const _TimeBadge({
    required this.label,
    required this.isActive,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final fg = onDark
        ? (isActive ? Colors.white : Colors.white.withValues(alpha: 0.8))
        : (isActive ? colors.accent : colors.muted);
    final bg = onDark
        ? Colors.white.withValues(alpha: isActive ? 0.16 : 0.10)
        : (isActive ? colors.accentSoft : colors.edgeSoft);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.clock, size: 12.0, color: fg),
          const SizedBox(width: 5.0),
          Text(
            label,
            style: typography.caption.copyWith(
              color: fg,
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol baca lebar: satu-satunya elemen gelap penuh di blok giliran.
class _ReadButton extends StatelessWidget {
  final String label;
  final bool isDone;
  final VoidCallback onRead;

  /// Bila `true` (di dalam kartu gelap), tombol dibalik jadi terang: latar
  /// kertas, teks tinta — supaya tetap terlihat, bukan gelap di atas gelap.
  final bool onDark;

  const _ReadButton({
    required this.label,
    required this.isDone,
    required this.onRead,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    // Sudah dibaca: tombol tak ditawarkan lagi. Tak ada badge pengganti di sini
    // — penanda "selesai" hidup di overline atas kartu ("Selesai hari ini ·
    // Alhamdulillah"), jadi ruang bawah cukup dibiarkan tenang.
    if (isDone) return const SizedBox.shrink();

    final bg = onDark ? Colors.white : colors.ink;
    final fg = onDark ? const Color(0xFF111315) : colors.paper;

    return SizedBox(
      width: double.infinity,
      height: 48.0,
      child: FilledButton(
        onPressed: onRead,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.bookOpen, size: 17.0, color: fg),
            const SizedBox(width: 9.0),
            Text(
              label,
              style: typography.body.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
                fontSize: 15.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu giliran berikutnya sebagai baris datar di atas kertas, tanpa kartu.
///
/// Berisi nomor urut tenang, avatar pemegang, rentang bacaan sebagai baris
/// utama, dan meta "hari · jam" di bawahnya. Status terjadwal/missed tampil
/// sebagai label tenang di kanan, bukan alarm.
class _UpcomingSlotRow extends StatelessWidget {
  final KhatamRelaySlot slot;
  final List<KhatamGroupMember> members;
  final int index;

  const _UpcomingSlotRow({
    required this.slot,
    required this.members,
    this.index = 1,
  });

  /// Pemegang porsi bila consent-nya ada dan namanya cocok dengan anggota.
  KhatamGroupMember? get _holder => KhatamRelayBoard.holderOf(slot, members);

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agt',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final holder = _holder;
    final startTime = slot.timeRange.split('–').first.trim();
    final dateLabel =
        'Hari ${slot.dayNumber} · ${slot.date.day} '
        '${_months[slot.date.month - 1]}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nomor urut tenang sebagai penanda posisi pada papan.
          SizedBox(
            width: 18.0,
            child: Padding(
              padding: const EdgeInsets.only(top: 11.0),
              child: Text(
                '$index',
                textAlign: TextAlign.center,
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6.0),
          if (holder != null)
            GroupMemberAvatar(member: holder, size: 38.0)
          else
            _PlaceholderAvatar(
              icon: slot.isHidden ? LucideIcons.eyeOff : LucideIcons.userRound,
              size: 38.0,
            ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.verseRange,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3.0),
                Text(
                  slot.isHidden
                      ? 'Pemegang tersembunyi · $dateLabel'
                      : '${slot.holderLabel} · $dateLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Text(
            startTime,
            style: typography.body.copyWith(
              color: colors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 13.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bulatan netral untuk porsi tanpa pemegang tepercaya: ikon saja, tanpa
/// inisial, agar tidak menyiratkan orang tertentu.
class _PlaceholderAvatar extends StatelessWidget {
  final IconData icon;
  final double size;

  const _PlaceholderAvatar({required this.icon, this.size = 22.0});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.edgeSoft, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.5, color: colors.faint),
    );
  }
}

/// Satu baris catatan tenang saat bagian tidak punya isi.
class _QuietNote extends StatelessWidget {
  final String text;

  const _QuietNote(this.text);

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Text(
      text,
      style: typography.caption.copyWith(color: colors.faint, fontSize: 12.5),
    );
  }
}

/// Tautan masuk ke papan giliran (timeline lengkap).
///
/// Satu baris penuh dengan judul tenang dan tanda panah; menegaskan bahwa ini
/// pintu ke halaman lain, bukan aksi baca.
class _SeeAllRow extends StatelessWidget {
  final VoidCallback onTap;

  const _SeeAllRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        child: Row(
          children: [
            Icon(LucideIcons.calendarClock, size: 16.0, color: colors.body),
            const SizedBox(width: 9.0),
            Expanded(
              child: Text(
                'Lihat semua giliran',
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.0,
                ),
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 17.0, color: colors.faint),
          ],
        ),
      ),
    );
  }
}

/// Label seksi kecil di atas kertas: kalimat biasa, tenang, tanpa huruf besar
/// semua. Bertindak sebagai pemisah halus, bukan judul yang berteriak.
///
/// [trailing] adalah teks tenang di kanan, mis. jumlah anggota.
class _SectionLabel extends StatelessWidget {
  final String title;
  final String? trailing;

  const _SectionLabel({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 13.0,
              letterSpacing: 0.0,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: QurafySpacing.space3),
          Text(
            trailing!,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 12.0,
            ),
          ),
        ],
      ],
    );
  }
}

/// Baris pengaturan polos: ikon, judul + subjudul, chevron. Tanpa kotak.
class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  /// Menandai aksi berbahaya (mis. hapus permanen): ikon & label diberi warna
  /// merah agar tak terlewat, tapi tetap satu baris tenang — bukan tombol
  /// merah besar yang meneriakkan bahaya.
  final bool danger;

  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;
    const destructiveColor = Color(0xFFEF4444);

    final iconColor = danger ? destructiveColor : colors.body;
    final labelColor = danger ? destructiveColor : colors.ink;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: QurafySpacing.space3,
            horizontal: QurafySpacing.space1,
          ),
          child: Row(
            children: [
              Icon(icon, size: 19.0, color: iconColor),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: typography.body.copyWith(
                        color: labelColor,
                        fontWeight: FontWeight.w500,
                        fontSize: 14.5,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        subtitle!,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Icon(LucideIcons.chevronRight, size: 18.0, color: colors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Catatan grup arsip beserta jalan memulihkannya.
class _ArchivedNote extends StatelessWidget {
  final VoidCallback onRestore;

  const _ArchivedNote({required this.onRestore});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: QurafySpacing.all3,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.archive, size: 16.0, color: colors.muted),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                'Grup ini terarsip',
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            'Riwayat bacaan tetap tersimpan. Pulihkan untuk melanjutkan bareng lagi.',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          TextButton(
            onPressed: onRestore,
            style: TextButton.styleFrom(
              foregroundColor: colors.ink,
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
                vertical: QurafySpacing.space2,
              ),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.edge, width: 1.0),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
              ),
            ),
            child: Text(
              'Pulihkan grup',
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keadaan memuat: kerangka bertahap yang mengikuti susunan akhir.
class _DetailLoading extends StatelessWidget {
  const _DetailLoading();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget block(double height, double radius) => Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Container(
      color: colors.paper,
      child: ListView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top + QurafySpacing.space3,
          left: QurafySpacing.space5,
          right: QurafySpacing.space5,
        ),
        children: [
          // Header: judul + meta.
          block(30.0, QurafySpacing.radiusLg),
          const SizedBox(height: 8.0),
          block(16.0, QurafySpacing.radiusLg),
          const SizedBox(height: QurafySpacing.space6),
          // Baris angka.
          block(44.0, QurafySpacing.radiusLg),
          const SizedBox(height: QurafySpacing.space6),
          // Hero.
          block(190.0, 20.0),
          const SizedBox(height: QurafySpacing.space6),
          // Daftar anggota.
          block(60.0, QurafySpacing.radiusLg),
        ],
      ),
    );
  }
}

/// Keadaan galat: pesan tenang + tombol "Coba lagi".
///
/// Dipakai saat pemuatan detail grup gagal dan tak ada data lama untuk
/// ditampilkan — menggantikan kerangka memuat yang akan menggantung selamanya.
class _DetailError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _DetailError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      color: colors.paper,
      child: Center(
        child: Padding(
          padding: QurafySpacing.all5,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(LucideIcons.cloudOff, size: 40.0, color: colors.faint),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                'Gagal memuat grup',
                textAlign: TextAlign.center,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 17.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                message,
                textAlign: TextAlign.center,
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 14.0,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: QurafySpacing.space5),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.ink,
                  foregroundColor: colors.paper,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space5,
                    vertical: QurafySpacing.space3,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.rotateCcw,
                      size: 17.0,
                      color: colors.paper,
                    ),
                    const SizedBox(width: 9.0),
                    Text(
                      'Coba lagi',
                      style: typography.body.copyWith(
                        color: colors.paper,
                        fontWeight: FontWeight.w600,
                        fontSize: 15.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
