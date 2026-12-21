import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/network/timezone_interceptor.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/chips/qf_coming_soon_badge.dart';
import '../../../../core/widgets/inputs/qf_field_surface.dart';
import '../../../../core/widgets/inputs/qf_stepper_row.dart';
import '../../../../core/widgets/inputs/qf_surah_inline_picker.dart';
import '../../../../core/widgets/inputs/qf_date_field.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';
import '../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../../../core/widgets/qf_skeleton.dart';

import '../../domain/entities/group_user.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../bloc/my_group/my_group_bloc.dart';
import '../bloc/user_search/user_search_bloc.dart';
import '../l10n/khatam_group_labels.dart';
import '../widgets/group_member_avatar.dart';

/// Saklar rilis untuk opsi **Khatam Bersama** di bagian "Cara membaca".
///
/// Mode `bersama` masih ditunda di v1
/// (`docs/khatam-group-implementation-roadmap.md` §4) — server belum
/// mendukungnya. Nilainya `true`, jadi opsi itu tampil berlabel "Segera hadir"
/// dan **tidak bisa dipilih**.
///
/// Disimpan sebagai konstanta bernama, bukan nilai harfiah di pemanggilan,
/// supaya saat mode ini benar-benar dirilis cukup ubah satu baris di sini.
const bool kKhatamBersamaDikunci = true;

/// Membungkus [GroupUser] hasil pencarian menjadi [KhatamGroupMember] hanya
/// untuk keperluan tampilan avatar (foto/inisial). Anggota yang diundang
/// **tanpa** consent & tanpa progres — consent diatur anggota sendiri kelak,
/// bukan saat diundang (`docs` §10). [GroupUser.image] dibawa ikut supaya
/// kandidat yang sudah punya foto tampil dengan fotonya, bukan inisial.
KhatamGroupMember _asMember(GroupUser user) => KhatamGroupMember(
  id: user.id,
  name: user.name,
  image: user.image,
  isHost: false,
  hasConsent: false,
);

/// Apakah [date] jatuh pada hari ini (abaikan jam).
bool _isToday(DateTime date) => _isSameDay(date, DateTime.now());

/// Apakah [a] dan [b] menunjuk hari yang sama.
bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Juz awal tertinggi untuk rentang grup — juz 30 adalah akhir mushaf, jadi
/// mulai dari sana tidak menyisakan bacaan untuk dibagi (§3.20.2).
const int _maxStartJuz = 29;

/// Surah awal tertinggi untuk rentang grup — An-Naba (78), surah pertama juz
/// 30 (§3.20.2).
const int _maxStartSurah = 78;

/// Titik awal bacaan grup — menentukan rentang target yang dihitung grup.
///
/// Bukan teks bebas: pengguna memilih salah satu dari tiga bentuk yang stabil
/// ([full], [juz], [surah]). Mode [surah] sengaja **hanya** memilih surah;
/// bacaan selalu mulai dari ayat 1, sehingga tidak ada pemilih ayat.
enum _RangeMode { full, juz, surah }

/// Layar penuh "Buat Khatam Bareng" (`docs` §4).
///
/// Form berurutan: nama grup (wajib), mode, tanggal target, dan — **hanya bila
/// mode Khatam Bersama** — rentang target. Zona waktu sengaja **tidak**
/// ditampilkan: nilainya diambil dari perangkat saat grup dibuat, bukan field
/// yang dipilih pengguna.
///
/// Di bawah form ada bagian **Undang anggota**: host bisa mencari nama
/// pengguna dan menambahkannya sebagai anggota. Yang diundang masuk ke grup
/// sebagai anggota biasa; pembuat otomatis menjadi host.
///
/// Tata visual sengaja **flat & netral**: tanpa kartu, tanpa blok hijau besar.
/// Warna accent nyaris tidak dipakai — hanya tombol utama yang berwarna gelap
/// tegas. Pemisah antar bagian hanya garis tipis `edgeSoft`, sehingga layar
/// terasa tenang dan isian jadi fokus utama.
class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key});

  /// Membuka layar penuh dan mengembalikan grup yang dibuat, atau `null` bila
  /// dibatalkan. Kontrak sama seperti sheet sebelumnya, hanya presentasinya
  /// kini satu halaman penuh.
  static Future<KhatamGroup?> show(BuildContext context) {
    return Navigator.of(context).push<KhatamGroup>(
      MaterialPageRoute<KhatamGroup>(
        fullscreenDialog: true,
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => GetIt.I<MyGroupBloc>()),
            BlocProvider(create: (_) => GetIt.I<UserSearchBloc>()),
          ],
          child: const CreateGroupPage(),
        ),
      ),
    );
  }

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  KhatamGroupMode _mode = KhatamGroupMode.estafet;

  /// Tanggal mulai bacaan. Bila jatuh di hari yang belum tiba, dikirim sebagai
  /// `startDate` dan mengunci grup sampai tanggal itu lalu mulai otomatis
  /// (§3.20.2). Hari ini (bawaan) = grup bebas dimulai kapan saja.
  DateTime _startDate = DateTime.now();

  /// Tanggal selesai (dulu "tanggal target") — dikirim sebagai `targetDate`.
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));

  bool _showNameError = false;

  /// Rentang target grup: khatam penuh, mulai dari juz, atau mulai dari surah.
  _RangeMode _rangeMode = _RangeMode.full;

  /// Juz awal bila [_rangeMode] == [juz]. Nilai valid terakhir (1–29).
  int _startJuz = 1;

  /// Kolom angka juz — dipakai saat mode [juz]. Divalidasi 1–29.
  final TextEditingController _juzController = TextEditingController(text: '1');

  /// Nomor surah awal bila [_rangeMode] == [surah]. Bacaan selalu mulai dari
  /// ayat 1 surah ini — pemilih ayat sengaja tidak ada.
  int _startSurah = 1;

  /// Apakah kolom nama sudah berisi teks — dipakai untuk checklist syarat yang
  /// berubah hijau begitu terpenuhi.
  bool _nameFilled = false;

  /// Pengguna yang sudah dipilih untuk diundang, terurut sesuai penambahan.
  final List<GroupUser> _invited = [];

  /// Anggota yang diundang langsung masuk tanpa perlu ACC — dikirim sebagai
  /// `autoJoin` (§3.20.2). Default mati: undangan masuk sebagai `pending` sampai
  /// mereka menerima.
  bool _autoJoin = false;

  /// Aksi buat grup sedang berjalan.
  bool _isSubmitting = false;

  /// Pesan galat dari server saat pembuatan grup gagal, atau `null`.
  String? _submitError;

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    _juzController.dispose();
    super.dispose();
  }

  /// Surah yang sedang dipilih sebagai titik awal.
  SurahModel get _startSurahModel =>
      quranSurahs[(_startSurah - 1).clamp(0, quranSurahs.length - 1)];

  /// Ringkasan rentang target yang disimpan ke grup.
  ///
  /// - Khatam penuh → `null` (tak ada batas; porsi dihitung otomatis).
  /// - Dari juz → mis. `Mulai Juz 3 · sisa khatam`.
  /// - Dari surah → mis. `Mulai Al-Baqarah 1 · sisa khatam` (ayat selalu 1).
  String? _rangeLabel(AppLocalizations l10n) {
    switch (_rangeMode) {
      case _RangeMode.full:
        return null;
      case _RangeMode.juz:
        return l10n.khatamGroupRangeSummaryJuz(_startJuz);
      case _RangeMode.surah:
        return l10n.khatamGroupRangeSummarySurah(_startSurahModel.name);
    }
  }

  Set<String> get _invitedIds => _invited.map((m) => m.id).toSet();

  void _onSearchChanged(String query) {
    context.read<UserSearchBloc>().add(SearchUsers(query));
  }

  void _invite(GroupUser user) {
    setState(() => _invited.add(user));
    // Setelah menambah anggota, kosongkan pencarian supaya field & daftar hasil
    // kembali bersih — siap mencari orang berikutnya dari nol, alih-alih
    // menyisakan kueri lama dengan hasil yang tinggal sedikit.
    _searchController.clear();
    context.read<UserSearchBloc>().add(const ClearUserSearch());
  }

  void _uninvite(GroupUser user) {
    setState(() => _invited.removeWhere((m) => m.id == user.id));
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: _endDate,
      helpText: context.l10n.khatamGroupStartDatePicker,
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _pickEndDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate.isAfter(now) ? _startDate : now,
      lastDate: DateTime(now.year + 3),
      helpText: context.l10n.khatamGroupEndDatePicker,
    );
    if (picked != null) setState(() => _endDate = picked);
  }

  /// Langkah 1 membuat grup: periksa nama, lalu buka konfirmasi.
  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _showNameError = true);
      return;
    }
    _confirm(name);
  }

  /// Konfirmasi: tunjukkan ringkasan grup + siapa saja yang diundang sebelum
  /// benar-benar dibuat. Setelah disetujui, grup dikirim ke server lewat
  /// `CreateGroupEvent` ke [MyGroupBloc]; hasilnya ditangani [BlocListener] yang
  /// menutup halaman membawa grup, atau menampilkan galat.
  ///
  /// **Keterbatasan:** `CreateGroupParams` (§3.20.2) belum menerima `mode` —
  /// hanya nama, tanggal, mulai, timezone, daftar undangan, `autoJoin`, dan
  /// rentang bacaan (`startJuz`/`startSurah`). Pilihan mode tetap ditampilkan
  /// di form (dan di ringkasan) tetapi belum dikirim ke server sampai kontrak
  /// mendukungnya.
  Future<void> _confirm(String name) async {
    final range = _rangeLabel(context.l10n);
    final approved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ConfirmSheet(
        name: name,
        mode: _mode,
        startDate: _startDate,
        endDate: _endDate,
        range: range,
        invited: _invited,
        autoJoin: _autoJoin,
      ),
    );
    if (approved != true || !mounted) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final targetDate = _wireDate(_endDate);

    // `startDate` hanya dikirim bila jatuh di hari yang belum tiba — jadwal
    // mulai mengunci grup sampai tanggal itu lalu mulai otomatis (§3.20.2).
    // Kalau host memilih "hari ini" (bawaan), biarkan kosong: server menganggap
    // grup bebas dimulai kapan saja.
    final startDate = _isToday(_startDate) ? null : _wireDate(_startDate);

    // Zona **rumah** pengguna sebagai nama IANA (§3.20.2) — mis. `Asia/Jakarta`.
    // Diambil dari `FlutterTimezone` yang sama dengan header `X-Timezone`, bukan
    // `DateTime.timeZoneName` (itu singkatan/offset seperti `WIB`/`GMT+7` yang
    // justru ditolak server dengan `422 GROUP_TIMEZONE_INVALID`). Server
    // menyimpannya permanen sebagai zona grup, jadi jangan kirim zona sementara.
    final timezone = await TimezoneInterceptor.resolveClientTimezone();
    if (!mounted) return;

    context.read<MyGroupBloc>().add(
      CreateGroupEvent(
        name: name,
        targetDate: targetDate,
        timezone: timezone,
        inviteUserIds: _invitedIds.toList(),
        startDate: startDate,
        autoJoin: _autoJoin,
        // Khatam penuh → keduanya kosong (server membagi seluruh mushaf).
        startJuz: _rangeMode == _RangeMode.juz ? _startJuz : null,
        startSurah: _rangeMode == _RangeMode.surah ? _startSurah : null,
      ),
    );
  }

  /// Memformat [date] sebagai `YYYY-MM-DD` untuk payload wire (§3.20.2).
  String _wireDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    // "Hari ini" hanya relevan bila tanggal selesai jatuh hari ini.
    final isEndToday = _isToday(_endDate);

    return BlocListener<MyGroupBloc, MyGroupState>(
      listener: (context, state) {
        if (!mounted) return;
        switch (state) {
          case MyGroupLoaded(:final group):
            Navigator.of(context).pop(group);
          case MyGroupFailure(:final message, :final code):
            setState(() {
              _isSubmitting = false;
              _submitError = localizedKhatamGroupError(
                context.l10n,
                code,
                message,
              );
            });
          default:
            break;
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading: IconButton(
            icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
            onPressed: () => Navigator.of(context).pop(),
          ),
          titleSpacing: 0,
          title: Text(
            l10n.khatamGroupCreateTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w500,
              fontSize: 18.0,
            ),
          ),
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space2,
            QurafySpacing.space5,
            QurafySpacing.space8,
          ),
          children: [
            // Judul + satu kalimat pengantar. Tanpa blok hero: form yang tenang.
            Text(
              l10n.khatamGroupCreateHeading,
              // Judul halaman: hierarki dari ukuran (22) dan warna `ink`,
              // bukan dari bobot — sama dengan form Habit Baru.
              style: typography.heading.copyWith(
                color: colors.ink,
                fontSize: 22.0,
                fontWeight: FontWeight.w600,
                height: 1.25,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              l10n.khatamGroupCreateIntro,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),

            // ── Kartu 1: Detail grup ─────────────────────────────────────
            QfFormCard(
              title: l10n.khatamGroupDetailsSection,
              children: [
                QfTextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  // Nama grup wajib: saat gagal simpan, field ikut ditandai
                  // merah — bukan hanya mengandalkan banner di bawahnya.
                  isError: _showNameError,
                  onChanged: (value) {
                    final filled = value.trim().isNotEmpty;
                    if (filled == _nameFilled && !_showNameError) return;
                    setState(() {
                      _nameFilled = filled;
                      if (filled) _showNameError = false;
                    });
                  },
                  hint: l10n.khatamGroupNameHint,
                ),

                // Syarat terpenuhi: checklist kecil yang berubah hijau.
                if (_nameFilled) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _NameChecklistItem(
                    text: l10n.khatamGroupNameFilled,
                    isMet: true,
                    colors: colors,
                    typography: typography,
                  ),
                ] else ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _NameChecklistItem(
                    text: l10n.khatamGroupNameEmptyHint,
                    isMet: false,
                    colors: colors,
                    typography: typography,
                  ),
                ],

                // Error saat menekan "Buat grup" tanpa mengisi nama.
                if (_showNameError) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _InlineError(message: l10n.khatamGroupNameRequired),
                ],

                const QfCardDivider(),

                // Cara membaca — dua baris bertumpuk. Khatam Bersama belum
                // dirilis resmi, jadi berlabel "Segera hadir" dan dikunci
                // lewat `kKhatamBersamaDikunci` di atas file.
                _FieldLabel(l10n.khatamGroupHowToRead),
                const SizedBox(height: QurafySpacing.space2),
                _ModeOption(
                  title: KhatamGroupMode.estafet.localizedLabel(l10n),
                  description: KhatamGroupMode.estafet.localizedDescription(
                    l10n,
                  ),
                  icon: LucideIcons.repeat2,
                  isSelected: _mode == KhatamGroupMode.estafet,
                  onTap: () => setState(() => _mode = KhatamGroupMode.estafet),
                ),
                const SizedBox(height: 6.0),
                _ModeOption(
                  title: KhatamGroupMode.bersama.localizedLabel(l10n),
                  description: KhatamGroupMode.bersama.localizedDescription(
                    l10n,
                  ),
                  icon: LucideIcons.usersRound,
                  isSelected: _mode == KhatamGroupMode.bersama,
                  showComingSoonBadge: true,
                  isDisabled: kKhatamBersamaDikunci,
                  onTap: () => setState(() => _mode = KhatamGroupMode.bersama),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1.0),
                      child: Icon(
                        LucideIcons.info,
                        size: 13.0,
                        color: colors.faint,
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    Expanded(
                      child: Text(
                        l10n.khatamGroupModeLocked,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),

                const QfCardDivider(),

                // Rentang bacaan — semua pilihan inline, tanpa sheet.
                _FieldLabel(l10n.khatamGroupReadingRange),
                const SizedBox(height: QurafySpacing.space2),
                _RangeInlinePicker(
                  mode: _rangeMode,
                  onModeChanged: (mode) => setState(() => _rangeMode = mode),
                  juzController: _juzController,
                  juzValue: _startJuz,
                  onJuzChanged: (juz) => setState(() => _startJuz = juz),
                  selectedSurah: _startSurahModel,
                  onSurahSelected: (surah) =>
                      setState(() => _startSurah = surah.number),
                ),

                const QfCardDivider(),

                // Jadwal — mulai & selesai berdampingan.
                Row(
                  children: [
                    Expanded(
                      child: QfDateField(
                        label: l10n.khatamGroupStartDate,
                        value: khatamGroupLongDate(l10n, _startDate),
                        isToday: _isToday(_startDate),
                        onTap: _pickStartDate,
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: QfDateField(
                        label: l10n.khatamGroupEndDate,
                        value: isEndToday
                            ? l10n.coreTodayLabel
                            : khatamGroupLongDate(l10n, _endDate),
                        isToday: isEndToday,
                        onTap: _pickEndDate,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: QurafySpacing.space4),

            // ── Kartu 2: Undang anggota ──────────────────────────────────
            QfFormCard(
              title: l10n.khatamGroupInviteSection,
              children: [
                Text(
                  l10n.khatamGroupInviteHostNote,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                _AutoJoinToggle(
                  value: _autoJoin,
                  onChanged: (v) => setState(() => _autoJoin = v),
                ),
                const QfCardDivider(),
                QfTextField(
                  key: const Key('createGroup.searchField'),
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  hint: l10n.khatamGroupSearchUserHint,
                  prefixIcon: Icon(
                    LucideIcons.search,
                    size: 18.0,
                    color: colors.faint,
                  ),
                ),

                // Peserta terpilih — tumpukan avatar beranimasi (tetap).
                if (_invited.isNotEmpty) ...[
                  const SizedBox(height: QurafySpacing.space3),
                  _InvitedStack(members: _invited, onRemove: _uninvite),
                ],

                // Hasil pencarian — dari UserSearchBloc.
                BlocBuilder<UserSearchBloc, UserSearchState>(
                  builder: (context, searchState) {
                    if (searchState.status == UserSearchStatus.idle) {
                      return const SizedBox.shrink();
                    }
                    if (searchState.status == UserSearchStatus.loading) {
                      return const _SearchResultSkeleton();
                    }
                    if (searchState.status == UserSearchStatus.error) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: QurafySpacing.space3,
                        ),
                        child: Text(
                          (searchState.error?.trim().isNotEmpty ?? false)
                              ? localizedKhatamGroupError(
                                  l10n,
                                  searchState.errorCode,
                                  searchState.error,
                                )
                              : l10n.khatamGroupSearchFailed,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      );
                    }

                    final visible = searchState.results
                        .where((u) => !_invitedIds.contains(u.id))
                        .toList();
                    if (visible.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: QurafySpacing.space3,
                        ),
                        child: Text(
                          l10n.khatamGroupNoUserMatch,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final user in visible)
                          _SearchResultTile(
                            user: user,
                            onAdd: () => _invite(user),
                          ),
                      ],
                    );
                  },
                ),

                // Galat saat pembuatan grup gagal.
                if (_submitError != null) ...[
                  const SizedBox(height: QurafySpacing.space3),
                  _InlineError(message: _submitError!),
                ],
              ],
            ),

            const SizedBox(height: QurafySpacing.space6),
            QfButton(
              onPressed: _isSubmitting ? null : _submit,
              variant: QfButtonVariant.dark,
              size: QfButtonSize.lg,
              label: _isSubmitting
                  ? l10n.khatamGroupCreating
                  : l10n.khatamGroupCreateCta,
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// Aksi minor "Auto masuk": satu baris tipis — ikon · label · switch kecil.
///
/// Sengaja tanpa kotak/latar: ini opsi sekunder, bukan isian utama. Satu
/// keterangan muncul hanya saat aktif, agar barisnya tetap ringan.
class _AutoJoinToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _AutoJoinToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Icon(
            LucideIcons.userCheck,
            size: 16.0,
            color: value ? colors.accent : colors.muted,
          ),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.khatamGroupAutoJoin,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (value) ...[
                  const SizedBox(height: 1.0),
                  Text(
                    l10n.khatamGroupAutoJoinDesc,
                    style: typography.caption.copyWith(
                      color: colors.accent,
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          SizedBox(
            height: 28.0,
            child: Transform.scale(
              scale: 0.8,
              child: Switch.adaptive(
                value: value,
                activeThumbColor: colors.accent,
                activeTrackColor: colors.accentSoft,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner galat inline (nama kosong / gagal buat grup).
class _InlineError extends StatelessWidget {
  final String message;

  const _InlineError({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: 10.0,
      ),
      decoration: BoxDecoration(
        color: colors.danger.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: colors.danger, width: 1.0),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.alertCircle, size: 16.0, color: colors.danger),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              message,
              style: typography.body.copyWith(
                color: colors.danger,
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

/// begitu terpenuhi, abu tenang bila belum.
class _NameChecklistItem extends StatelessWidget {
  final String text;
  final bool isMet;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _NameChecklistItem({
    required this.text,
    required this.isMet,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          isMet ? LucideIcons.checkCircle : LucideIcons.circle,
          size: 15.0,
          color: isMet ? colors.accent : colors.faint,
        ),
        const SizedBox(width: 7.0),
        Expanded(
          child: Text(
            text,
            style: typography.caption.copyWith(
              color: isMet ? colors.accent : colors.muted,
              fontSize: 12.0,
              fontWeight: isMet ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

/// Baris pilihan bertipe "radio": ikon · judul + deskripsi · penanda pilih.
///
/// Memakai **bahan yang sama** dengan kontrol pilihan lain di aplikasi
/// ([QfFieldSurface]): gradasi `edgeSoft` → `surface` untuk keadaan diam, dan
/// `accentFaint` → `surface` saat terpilih. Tidak ada garis tepi tebal atau
/// latar hijau pekat — pilihan aktif ditandai titik accent kecil di kanan,
/// persis seperti [QfPill]. Dengan begitu form ini terasa satu tangan dengan
/// isian lain di layar yang sama.
///
/// Opsi yang belum dirilis bisa **diberi label** tanpa serta-merta dimatikan —
/// dua hal itu dipisah supaya alurnya bisa diuji sebelum rilis.
class _ModeOption extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  /// Tampilkan lencana "Segera hadir" di samping judul.
  ///
  /// Ini murni penanda visual; ia tidak memengaruhi bisa-tidaknya opsi
  /// diketuk. Lihat [isDisabled] untuk itu.
  final bool showComingSoonBadge;

  /// Matikan opsi: turun ke nada pucat dan berhenti merespons sentuhan,
  /// mengikuti perilaku `QfPill(enabled: false)`.
  ///
  /// Mode `bersama` ditunda di v1
  /// (`docs/khatam-group-implementation-roadmap.md` §4). Saat rilis, opsi itu
  /// harus `isDisabled: true` — kalau tidak, pengguna bisa membuat grup dengan
  /// mode yang belum didukung server. Selama pengujian nilainya `false`.
  final bool isDisabled;

  const _ModeOption({
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.showComingSoonBadge = false,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final isActive = isSelected && !isDisabled;

    return Semantics(
      button: true,
      selected: isActive,
      enabled: !isDisabled,
      label: showComingSoonBadge ? l10n.khatamGroupComingSoon(title) : title,
      child: GestureDetector(
        // `onTap` di-null-kan hanya saat opsi memang dimatikan: baris tetap
        // terbaca, tapi tidak merespons ketukan.
        onTap: isDisabled ? null : onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space3,
            vertical: 12.0,
          ),
          decoration: BoxDecoration(
            // Bahan yang sama dengan pill & isian: gradasi yang berakhir di
            // `surface`, sehingga tidak terbaca sebagai kotak bergaris.
            gradient: isActive
                ? QfFieldSurface.selectedGradientOf(context)
                : QfFieldSurface.gradientOf(context),
            borderRadius: BorderRadius.circular(14.0),
            // Garis setipis mungkin hanya untuk menutup tepi gradasi, bukan
            // sebagai penanda — sama seperti `QfPill`.
            border: isActive
                ? Border.all(
                    color: colors.accent.withValues(alpha: 0.10),
                    width: 1.0,
                  )
                : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18.0,
                color: isDisabled
                    ? colors.faint
                    : (isActive ? colors.accent : colors.muted),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Judul + lencana dalam satu baris, tapi keduanya bisa
                    // menyusut di layar sempit.
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.copyWith(
                              color: isDisabled
                                  ? colors.muted
                                  : colors.ink.withValues(alpha: 0.90),
                              fontWeight: isActive
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              fontSize: 14.0,
                            ),
                          ),
                        ),
                        if (showComingSoonBadge) ...[
                          const SizedBox(width: 8.0),
                          Flexible(child: QfComingSoonBadge()),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: isDisabled
                            ? colors.faint
                            : colors.muted.withValues(alpha: 0.90),
                        fontSize: 12.0,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              // Penanda aktif: centang yang muncul/menghilang dengan fade.
              //
              // Ruangnya selalu disediakan selebar ikon — kalau `SizedBox`
              // ikut menyusut, teks di sebelahnya akan bergeser setiap kali
              // pilihan berubah. Hanya opasitasnya yang dianimasikan, jadi
              // baris tetap diam di tempat.
              const SizedBox(width: 10.0),
              SizedBox(
                width: 18.0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  opacity: isActive ? 1.0 : 0.0,
                  child: Icon(
                    LucideIcons.check,
                    size: 18.0,
                    color: colors.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Label kecil di atas kelompok kontrol (mis. "Rentang bacaan").
class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      text,
      // Label kelompok kontrol: penanda bagian, bukan judul — cukup warna
      // `muted` dan ukuran kecil, bobot w400 seperti helper di form lain.
      style: typography.caption.copyWith(
        color: colors.muted,
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
      ),
    );
  }
}

/// Pemilih rentang bacaan **inline** di dalam form — tanpa bottom sheet.
///
/// Tab bar gaya pil (sama seperti layar rencana) di atas, lalu isi yang
/// menyesuaikan langsung di bawahnya: keterangan singkat, stepper juz, atau
/// picker surah dengan pencarian. Semua terlihat sebagai satu blok form tenang.
///
/// Pickernya memakai [QfSurahInlinePicker] yang sama dengan layar rencana
/// individu — satu widget bersama agar tampilannya tak lagi bercabang.
class _RangeInlinePicker extends StatelessWidget {
  final _RangeMode mode;
  final ValueChanged<_RangeMode> onModeChanged;
  final TextEditingController juzController;
  final int juzValue;
  final ValueChanged<int> onJuzChanged;
  final SurahModel selectedSurah;
  final ValueChanged<SurahModel> onSurahSelected;

  const _RangeInlinePicker({
    required this.mode,
    required this.onModeChanged,
    required this.juzController,
    required this.juzValue,
    required this.onJuzChanged,
    required this.selectedSurah,
    required this.onSurahSelected,
  });

  /// Urutan label mengikuti urutan [_RangeMode] — dipakai oleh
  /// [QfSegmentedTabs].
  List<String> _labels(AppLocalizations l10n) => [
    l10n.khatamGroupRangeFullTab,
    l10n.khatamGroupRangeJuzTab,
    l10n.khatamGroupRangeSurahTab,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tab bar pil — seragam dengan layar rencana individu.
        QfSegmentedTabs(
          labels: _labels(l10n),
          selectedIndex: mode.index,
          onChanged: (index) => onModeChanged(_RangeMode.values[index]),
        ),

        const SizedBox(height: QurafySpacing.space3),

        // Isi menyesuaikan bentuk terpilih — langsung terlihat, tanpa sheet.
        switch (mode) {
          _RangeMode.full => _RangeHint(
            icon: LucideIcons.bookOpen,
            text: l10n.khatamGroupRangeFull,
            colors: colors,
            typography: typography,
          ),
          _RangeMode.juz => QfStepperRow(
            label: l10n.khatamGroupStartJuzLabel,
            helper: l10n.khatamGroupStartJuzHelper,
            controller: juzController,
            min: 1,
            max: _maxStartJuz,
            // Tombol diturunkan otomatis dari min/max oleh QfStepperRow.
            canDecrement: juzValue > 1,
            canIncrement: juzValue < _maxStartJuz,
            onDecrement: () =>
                onJuzChanged((juzValue - 1).clamp(1, _maxStartJuz)),
            onIncrement: () =>
                onJuzChanged((juzValue + 1).clamp(1, _maxStartJuz)),
            onChanged: (raw) {
              final parsed = int.tryParse(raw);
              if (parsed != null) onJuzChanged(parsed.clamp(1, _maxStartJuz));
            },
          ),
          _RangeMode.surah => QfSurahInlinePicker(
            selected: selectedSurah,
            onSelected: onSurahSelected,
            maxSurah: _maxStartSurah,
          ),
        },
      ],
    );
  }
}

/// Keterangan tenang untuk pilihan "Khatam penuh".
class _RangeHint extends StatelessWidget {
  final IconData icon;
  final String text;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _RangeHint({
    required this.icon,
    required this.text,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: 12.0,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Text(
              text,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Anggota terpilih — **avatar bertumpuk yang beranimasi menyebar ke daftar**.
///
/// Saat diam, anggota tampil sebagai **tumpukan avatar** yang bertindih rapat
/// dengan info "N diundang". Saat diketuk, tumpukan mengembang: tiap entri
/// melebar dan menata diri menjadi **Wrap rapat** (avatar · nama · silang,
/// tanpa jarak, turun baris bila perlu). Ketuk lagi untuk merapatkan.
///
/// Wrap tak bisa diposisikan beranimasi seperti Stack, jadi dua tata letak
/// ditumpuk dan disilangkan ([AnimatedBuilder] + opacity): tumpukan memudar
/// keluar sementara daftar memudar masuk & melebar — perpindahannya terasa
/// mengalir, bukan meloncat.
class _InvitedStack extends StatefulWidget {
  final List<GroupUser> members;
  final ValueChanged<GroupUser> onRemove;

  const _InvitedStack({required this.members, required this.onRemove});

  /// Ukuran avatar dalam keadaan diam.
  static const double avatarSize = 38.0;

  /// Lebar satu entri saat terbuka penuh (avatar + nama + tombol silang).
  /// Lebarnya cukup untuk nama lengkap; yang lebih panjang dipotong elipsis.
  static const double itemWidth = 168.0;

  @override
  State<_InvitedStack> createState() => _InvitedStackState();
}

class _InvitedStackState extends State<_InvitedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  late final Animation<double> _spread = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_controller.isCompleted ||
        _controller.status == AnimationStatus.forward) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return GestureDetector(
      onTap: _toggle,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _spread,
        builder: (context, _) {
          final t = _spread.value;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Daftar (Wrap) — lapisan yang tampil saat terbuka. Selalu
              // dibangun agar tingginya mengatur wadah; yang beranimasi adalah
              // lebar tiap entri + opasitasnya.
              Opacity(
                opacity: t,
                child: IgnorePointer(
                  ignoring: t < 0.5,
                  child: _buildWrap(colors, typography, t),
                ),
              ),
              // Tumpukan — lapisan yang tampil saat tertutup, memudar keluar.
              if (t < 1)
                Positioned(
                  left: 0,
                  top: 0,
                  right: 0,
                  child: IgnorePointer(
                    ignoring: t >= 0.5,
                    child: Opacity(
                      opacity: 1 - t,
                      child: _buildStack(colors, typography, t, l10n),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Lapisan daftar: tiap entri melebar dari [size] ke [itemWidth] mengikuti
  /// [t], lalu ditata rapat dengan `Wrap` (tanpa jarak).
  Widget _buildWrap(
    QurafyColors colors,
    QurafyTypography typography,
    double t,
  ) {
    const size = _InvitedStack.avatarSize;
    final width = size + (_InvitedStack.itemWidth - size) * t;

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 0,
        runSpacing: QurafySpacing.space2,
        children: [
          for (final member in widget.members)
            SizedBox(
              width: width,
              height: size,
              child: _InvitedEntry(
                member: member,
                detail: t,
                onRemove: () => widget.onRemove(member),
                colors: colors,
                typography: typography,
              ),
            ),
        ],
      ),
    );
  }

  /// Lapisan tumpukan: avatar bertindih rapat + info "N diundang".
  Widget _buildStack(
    QurafyColors colors,
    QurafyTypography typography,
    double t,
    AppLocalizations l10n,
  ) {
    const size = _InvitedStack.avatarSize;
    // Jarak antar-titik avatar: cukup renggang agar tiap bulatan terbaca, tapi
    // tetap bertumpuk rapi (sisa yang terlihat ≈ 22 dari 38 px).
    const overlapped = 22.0;
    final count = widget.members.length;
    final width = count == 0 ? 0.0 : overlapped * (count - 1) + size;
    final info = (1 - t / 0.35).clamp(0.0, 1.0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: width,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < count; i++)
                Positioned(
                  left: i * overlapped,
                  top: 0,
                  child: GroupMemberAvatar(
                    member: _asMember(widget.members[i]),
                    size: size,
                    photo: widget.members[i].image,
                    showRing: true,
                    ringColor: colors.paper,
                  ),
                ),
            ],
          ),
        ),
        if (info > 0) ...[
          const SizedBox(width: QurafySpacing.space3),
          Opacity(
            opacity: info,
            child: Text(
              l10n.khatamGroupInvitedCount(count),
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Satu entri daftar: avatar · nama · tombol silang, berdampingan.
///
/// Nama & silang memudar masuk mengikuti [detail] (0 → tersembunyi, 1 → penuh)
/// sehingga saat wadah masih sempit ia tampak seperti avatar saja.
class _InvitedEntry extends StatelessWidget {
  final GroupUser member;
  final double detail;
  final VoidCallback onRemove;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _InvitedEntry({
    required this.member,
    required this.detail,
    required this.onRemove,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    final reveal = ((detail - 0.4) / 0.6).clamp(0.0, 1.0);
    const size = _InvitedStack.avatarSize;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GroupMemberAvatar(
          member: _asMember(member),
          size: size,
          photo: member.image,
          showRing: true,
          ringColor: colors.paper,
        ),
        Flexible(
          child: IgnorePointer(
            ignoring: reveal < 0.5,
            child: Opacity(
              opacity: reveal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 6.0),
                  Flexible(
                    child: Text(
                      // Nama lengkap, bukan hanya nama depan.
                      member.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 13.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  GestureDetector(
                    onTap: onRemove,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 20.0,
                      height: 20.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.x,
                        size: 13.0,
                        color: colors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Satu baris hasil pencarian: avatar · nama · tombol tambah (netral).
class _SearchResultTile extends StatelessWidget {
  final GroupUser user;
  final VoidCallback onAdd;

  const _SearchResultTile({required this.user, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onAdd,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 2.0),
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space2,
          vertical: 10.0,
        ),
        child: Row(
          children: [
            GroupMemberAvatar(
              member: _asMember(user),
              size: 36.0,
              photo: user.image,
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Text(
                user.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Container(
              width: 30.0,
              height: 30.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(LucideIcons.plus, size: 16.0, color: colors.ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kerangka baris hasil pencarian saat memuat.
///
/// Mengikuti bentuk [_SearchResultTile] — avatar bulat, satu baris nama, lalu
/// tombol tambah bulat — supaya saat data tiba barisnya tidak "meloncat".
/// Barisnya memakai shimmer halus ([QfShimmer]) alih-alih spinner.
class _SearchResultSkeleton extends StatelessWidget {
  /// Jumlah baris kerangka; 3 cukup untuk mengisi ruang tanpa berlebihan.
  static const int _rows = 3;

  const _SearchResultSkeleton();

  @override
  Widget build(BuildContext context) {
    return QfShimmer(
      child: Column(
        children: [
          for (var i = 0; i < _rows; i++)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space2,
                vertical: 10.0,
              ),
              child: Row(
                children: [
                  const QfSkeleton.circle(size: 36.0),
                  const SizedBox(width: QurafySpacing.space3),
                  // Nama panjangnya bervariasi agar terasa natural.
                  Expanded(
                    child: QfSkeleton(
                      width: i.isEven ? 140.0 : 108.0,
                      height: 14.0,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  const QfSkeleton.circle(size: 30.0),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Kepala sheet seragam: drag handle + judul.
class _SheetShell extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SheetShell({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: QurafySpacing.space3),
                child: Container(
                  width: 32.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  QurafySpacing.space4,
                  QurafySpacing.space4,
                  QurafySpacing.space4,
                  QurafySpacing.space2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 18.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              // Isi sheet dibatasi tinggi layar dan bisa menggulir agar muat di
              // layar pendek tanpa overflow.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sheet konfirmasi sebelum grup benar-benar dibuat.
///
/// Ringkasan ringkas: nama, mode, tanggal mulai & selesai, rentang, jumlah
/// anggota, dan siapa saja yang diundang — lalu satu tombol tegas.
class _ConfirmSheet extends StatelessWidget {
  final String name;
  final KhatamGroupMode mode;
  final DateTime startDate;
  final DateTime endDate;
  final String? range;
  final List<GroupUser> invited;
  final bool autoJoin;

  const _ConfirmSheet({
    required this.name,
    required this.mode,
    required this.startDate,
    required this.endDate,
    required this.range,
    required this.invited,
    required this.autoJoin,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final totalPeople = invited.length + 1; // Pembuat + yang diundang.

    return _SheetShell(
      title: l10n.khatamGroupConfirmTitle,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            QurafySpacing.space2,
            QurafySpacing.space4,
            QurafySpacing.space4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                // Nama grup adalah nilai utama sheet — ukuran 20 & warna `ink`
                // sudah menonjolkannya; bobot w600 cukup, tanpa w700.
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 20.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              _ConfirmRow(
                label: l10n.khatamGroupConfirmMode,
                value: mode.localizedLabel(l10n),
              ),
              const SizedBox(height: QurafySpacing.space3),
              _ConfirmRow(
                label: l10n.khatamGroupConfirmStart,
                value: khatamGroupLongDate(l10n, startDate),
              ),
              const SizedBox(height: QurafySpacing.space3),
              _ConfirmRow(
                label: l10n.khatamGroupConfirmEnd,
                value: khatamGroupLongDate(l10n, endDate),
              ),
              if (range != null) ...[
                const SizedBox(height: QurafySpacing.space3),
                _ConfirmRow(label: l10n.khatamGroupConfirmRange, value: range!),
              ],
              const SizedBox(height: QurafySpacing.space3),
              _ConfirmRow(
                label: l10n.khatamGroupConfirmMembers,
                value: invited.isEmpty
                    ? l10n.khatamGroupYouFirst
                    : l10n.khatamGroupPeopleIncludingYou(totalPeople),
              ),
              if (invited.isNotEmpty) ...[
                const SizedBox(height: QurafySpacing.space3),
                _ConfirmRow(
                  label: l10n.khatamGroupConfirmJoin,
                  value: autoJoin
                      ? l10n.khatamGroupJoinAuto
                      : l10n.khatamGroupJoinConfirm,
                ),
              ],
              if (invited.isNotEmpty) ...[
                const SizedBox(height: QurafySpacing.space3),
                _InvitedPreview(invited: invited),
              ],
              const SizedBox(height: QurafySpacing.space6),
              QfButton(
                onPressed: () => Navigator.of(context).pop(true),
                variant: QfButtonVariant.dark,
                size: QfButtonSize.lg,
                label: l10n.khatamGroupCreateCta,
                expand: true,
              ),
              const SizedBox(height: QurafySpacing.space2),
              QfButton(
                onPressed: () => Navigator.of(context).pop(false),
                variant: QfButtonVariant.secondary,
                size: QfButtonSize.lg,
                label: l10n.khatamGroupBackToEdit,
                expand: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  final String label;
  final String value;

  const _ConfirmRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104.0,
          child: Text(
            label,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Pratinjau avatar bertumpuk + nama-nama yang diundang di sheet konfirmasi.
///
/// Tumpukan dibatasi [maxVisible] avatar; sisanya diringkas jadi badge **+N**
/// (jumlah yang disembunyikan), sama seperti baris kehadiran di ruang tunggu.
class _InvitedPreview extends StatelessWidget {
  final List<GroupUser> invited;

  /// Jumlah avatar yang tampil sebelum diringkas jadi badge **+N**.
  static const int maxVisible = 5;

  const _InvitedPreview({required this.invited});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    const size = 32.0;
    const overlap = 10.0;
    const step = size - overlap;

    final visible = invited.take(maxVisible).toList();
    final hiddenCount = invited.length - visible.length;

    // Badge +N menempati langkah tumpukan berikutnya, jadi ia menimpa avatar
    // terakhir seperti anggota lain — menyatu, bukan berdiri terpisah.
    final stackCount = visible.length + (hiddenCount > 0 ? 1 : 0);
    final stackWidth = stackCount == 0 ? 0.0 : step * (stackCount - 1) + size;

    // Nama: cukup untuk yang tampil, lalu "+N lainnya" bila masih ada sisa.
    final names = visible.map((m) => m.name.split(' ').first).join(', ');
    final label = hiddenCount > 0
        ? l10n.khatamGroupMoreNames(names, hiddenCount)
        : names;

    return Row(
      children: [
        SizedBox(
          width: stackWidth,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < visible.length; i++)
                Positioned(
                  left: i * step,
                  child: GroupMemberAvatar(
                    member: _asMember(visible[i]),
                    size: size,
                    photo: visible[i].image,
                    showRing: true,
                    ringColor: colors.surface,
                  ),
                ),
              if (hiddenCount > 0)
                Positioned(
                  left: visible.length * step,
                  child: GroupMoreBadge(
                    count: hiddenCount,
                    size: size,
                    ringColor: colors.surface,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
