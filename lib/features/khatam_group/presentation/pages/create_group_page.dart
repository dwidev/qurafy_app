import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/network/timezone_interceptor.dart';
import '../../../../core/utils/search_text.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/inputs/qf_stepper_field.dart';
import '../../../../core/widgets/nav/qf_tab_bar.dart';
import '../../../../core/widgets/qf_skeleton.dart';

import '../../domain/entities/group_user.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../bloc/my_group/my_group_bloc.dart';
import '../bloc/user_search/user_search_bloc.dart';
import '../widgets/group_member_avatar.dart';

/// Warna error tegas untuk form ini.
///
/// Palet `QurafyColors.miss` terlalu pucat untuk border/teks (merah 10%),
/// sehingga pesan validasi nyaris tak terlihat. Dua nada solid ini dipakai
/// khusus agar error jelas terbaca, apa pun temanya.
const Color _errorBorder = Color(0xFFDC2626);
const Color _errorFill = Color(0xFFFEF2F2);

/// Membungkus [GroupUser] hasil pencarian menjadi [KhatamGroupMember] hanya
/// untuk keperluan tampilan avatar (inisial). Anggota yang diundang **tanpa**
/// consent & tanpa progres — consent diatur anggota sendiri kelak, bukan saat
/// diundang (`docs` §10).
KhatamGroupMember _asMember(GroupUser user) => KhatamGroupMember(
  id: user.id,
  name: user.name,
  isHost: false,
  hasConsent: false,
);

/// Nama bulan Indonesia — dipakai untuk label tanggal panjang.
const List<String> _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Tanggal panjang berbahasa Indonesia, mis. `6 Okt 2026`.
String _formatLong(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

/// Apakah [date] jatuh pada hari ini (abaikan jam).
bool _isToday(DateTime date) => _isSameDay(date, DateTime.now());

/// Apakah [a] dan [b] menunjuk hari yang sama.
bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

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

  /// Juz awal bila [_rangeMode] == [juz]. Nilai valid terakhir (1–30).
  int _startJuz = 1;

  /// Kolom angka juz — dipakai saat mode [juz]. Divalidasi 1–30.
  final TextEditingController _juzController = TextEditingController(text: '1');

  /// Nomor surah awal bila [_rangeMode] == [surah]. Bacaan selalu mulai dari
  /// ayat 1 surah ini — pemilih ayat sengaja tidak ada.
  int _startSurah = 1;

  /// Kueri pencarian surah di picker inline (bukan bottom sheet).
  String _surahQuery = '';

  /// Pengendali kolom cari surah — supaya pencarian bisa dikosongkan saat
  /// picker dibuka/ditutup, bukan hanya nilai state-nya.
  final TextEditingController _surahSearchController = TextEditingController();

  /// Apakah container pemilih surah sedang terbuka. Tertutup = hanya tampil
  /// surah terpilih + tombol "Pilih surah". Setelah memilih, container menutup.
  bool _surahPicking = false;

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
    _surahSearchController.dispose();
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
  String? get _rangeLabel {
    switch (_rangeMode) {
      case _RangeMode.full:
        return null;
      case _RangeMode.juz:
        return 'Mulai Juz $_startJuz · sisa khatam';
      case _RangeMode.surah:
        return 'Mulai ${_startSurahModel.name} 1 · sisa khatam';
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
      helpText: 'Pilih tanggal mulai',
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
      helpText: 'Pilih tanggal selesai',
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
  /// **Keterbatasan:** `CreateGroupParams` (§3.20.2) belum menerima `mode` atau
  /// `range` — hanya nama, tanggal target, tanggal mulai, timezone, daftar
  /// undangan, dan `autoJoin`. Pilihan mode & rentang tetap ditampilkan di form
  /// (dan di ringkasan) agar alurnya tak berubah, tetapi belum dikirim ke server
  /// sampai kontrak mendukungnya.
  Future<void> _confirm(String name) async {
    final range = _rangeLabel;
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
    // "Hari ini" hanya relevan bila tanggal selesai jatuh hari ini.
    final isEndToday = _isToday(_endDate);

    return BlocListener<MyGroupBloc, MyGroupState>(
      listener: (context, state) {
        if (!mounted) return;
        switch (state) {
          case MyGroupLoaded(:final group):
            Navigator.of(context).pop(group);
          case MyGroupFailure(:final message):
            setState(() {
              _isSubmitting = false;
              _submitError = message;
            });
          default:
            break;
        }
      },
      child: Scaffold(
        backgroundColor: colors.paper,
        appBar: AppBar(
          backgroundColor: colors.paper,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading: IconButton(
            icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
            onPressed: () => Navigator.of(context).pop(),
          ),
          titleSpacing: 0,
          title: Text(
            'Buat Khatam Bareng',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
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
              'Satu khatam, dibagi bersama',
              style: typography.heading.copyWith(
                color: colors.ink,
                fontSize: 22.0,
                fontWeight: FontWeight.w700,
                height: 1.25,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              'Ajak keluarga atau teman menuntaskan bacaan. Tiap orang membaca di '
              'waktunya sendiri.',
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),

            // ── Kartu 1: Detail grup ─────────────────────────────────────
            _FormCard(
              title: 'Detail grup',
              children: [
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  onChanged: (value) {
                    final filled = value.trim().isNotEmpty;
                    if (filled == _nameFilled && !_showNameError) return;
                    setState(() {
                      _nameFilled = filled;
                      if (filled) _showNameError = false;
                    });
                  },
                  decoration: _inputDecoration(
                    colors,
                    hint: 'Nama grup, mis. Khatam Keluarga',
                    hasError: _showNameError,
                  ),
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                  ),
                ),

                // Syarat terpenuhi: checklist kecil yang berubah hijau.
                if (_nameFilled) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _NameChecklistItem(
                    text: 'Nama grup sudah diisi',
                    isMet: true,
                    colors: colors,
                    typography: typography,
                  ),
                ] else ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _NameChecklistItem(
                    text: 'Isi nama grup untuk melanjutkan',
                    isMet: false,
                    colors: colors,
                    typography: typography,
                  ),
                ],

                // Error saat menekan "Buat grup" tanpa mengisi nama.
                if (_showNameError) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _InlineError(message: 'Nama grup tidak boleh kosong.'),
                ],

                const _CardDivider(),

                // Cara membaca — dua opsi bertumpuk.
                const _FieldLabel('Cara membaca'),
                const SizedBox(height: QurafySpacing.space2),
                _ModeOption(
                  title: KhatamGroupMode.estafet.label,
                  description: KhatamGroupMode.estafet.description,
                  icon: LucideIcons.users,
                  isSelected: _mode == KhatamGroupMode.estafet,
                  onTap: () => setState(() => _mode = KhatamGroupMode.estafet),
                ),
                const SizedBox(height: QurafySpacing.space2),
                _ModeOption(
                  title: KhatamGroupMode.bersama.label,
                  description: KhatamGroupMode.bersama.description,
                  icon: LucideIcons.usersRound,
                  isSelected: _mode == KhatamGroupMode.bersama,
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
                        'Mode tidak bisa diubah setelah grup dibuat.',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),

                const _CardDivider(),

                // Rentang bacaan — semua pilihan inline, tanpa sheet.
                const _FieldLabel('Rentang bacaan'),
                const SizedBox(height: QurafySpacing.space2),
                _RangeInlinePicker(
                  mode: _rangeMode,
                  onModeChanged: (mode) => setState(() => _rangeMode = mode),
                  juzController: _juzController,
                  juzValue: _startJuz,
                  onJuzChanged: (juz) => setState(() => _startJuz = juz),
                  selectedSurah: _startSurahModel,
                  isPickingSurah: _surahPicking,
                  onToggleSurahPicker: () => setState(() {
                    _surahPicking = !_surahPicking;
                    // Buka/tutup picker selalu mulai dari pencarian bersih —
                    // bersihkan state sekaligus teks di kolomnya.
                    _surahQuery = '';
                    _surahSearchController.clear();
                  }),
                  surahSearchController: _surahSearchController,
                  surahQuery: _surahQuery,
                  onSurahQueryChanged: (q) => setState(() => _surahQuery = q),
                  onSurahSelected: (surah) => setState(() {
                    _startSurah = surah.number;
                    _surahQuery = '';
                    _surahSearchController.clear();
                    // Pilih selesai → tutup container picker.
                    _surahPicking = false;
                  }),
                ),

                const _CardDivider(),

                // Jadwal — mulai & selesai berdampingan.
                Row(
                  children: [
                    Expanded(
                      child: _DateField(
                        label: 'Tanggal mulai',
                        value: _formatLong(_startDate),
                        isToday: _isToday(_startDate),
                        onTap: _pickStartDate,
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: _DateField(
                        label: 'Tanggal selesai',
                        value: isEndToday ? 'Hari ini' : _formatLong(_endDate),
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
            _FormCard(
              title: 'Undang anggota',
              children: [
                Text(
                  'Kamu otomatis jadi host. Cari nama untuk menambah anggota — '
                  'bisa juga menyusul lewat kode undangan nanti.',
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
                const _CardDivider(),
                TextField(
                  key: const Key('createGroup.searchField'),
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  decoration:
                      _inputDecoration(
                        colors,
                        hint: 'Cari nama pengguna',
                      ).copyWith(
                        prefixIcon: Icon(
                          LucideIcons.search,
                          size: 18.0,
                          color: colors.faint,
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 42.0,
                          minHeight: 42.0,
                        ),
                      ),
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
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
                          searchState.error ?? 'Pencarian gagal.',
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
                          'Tidak ada pengguna yang cocok.',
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
            SizedBox(
              width: double.infinity,
              child: QfButton(
                onPressed: _isSubmitting ? null : _submit,
                variant: QfButtonVariant.dark,
                size: QfButtonSize.lg,
                label: _isSubmitting ? 'Membuat…' : 'Buat grup',
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    QurafyColors colors, {
    required String hint,
    bool hasError = false,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: hasError ? _errorFill : colors.surface,
      hintStyle: TextStyle(color: colors.faint, fontSize: 15.0),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14.0,
        vertical: 14.0,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(
          color: hasError ? _errorBorder : colors.edge,
          width: hasError ? 1.5 : 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(
          color: hasError ? _errorBorder : colors.ink,
          width: 1.4,
        ),
      ),
    );
  }
}

/// Kartu putih lembut yang membungkus satu kelompok isian.
///
/// Bahasa visual "clean & modern": permukaan `surface` ber-radius 20, tanpa
/// border keras, dengan bayangan sangat halus agar terangkat tipis dari kertas.
/// Isi kartu dipisah [kartu lain][_CardDivider] alih-alih garis luar per-field.
class _FormCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _FormCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space4,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          ...children,
        ],
      ),
    );
  }
}

/// Garis pemisah tipis antar-blok di dalam [_FormCard].
class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space4),
      child: Container(height: 1.0, color: context.colors.edgeSoft),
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
                  'Auto masuk',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (value) ...[
                  const SizedBox(height: 1.0),
                  Text(
                    'Yang diundang langsung ikut, tanpa konfirmasi.',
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
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: 10.0,
      ),
      decoration: BoxDecoration(
        color: _errorFill,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: _errorBorder, width: 1.0),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.alertCircle, size: 16.0, color: _errorBorder),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              message,
              style: typography.body.copyWith(
                color: _errorBorder,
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

/// Field tanggal ringkas: label kecil + nilai tebal + ikon kalender.
///
/// Lebar dijaga kecil agar dua field (mulai & selesai) muat berdampingan.
/// Bila [isToday], field ditandai hijau lembut + pil "Hari ini" agar jelas.
class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  /// Tanggal jatuh hari ini — beri penekanan hijau + pil "Hari ini".
  final bool isToday;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.isToday = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space3,
          vertical: 11.0,
        ),
        decoration: BoxDecoration(
          color: isToday ? colors.accentSoft : colors.paper,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: isToday ? colors.accent.withValues(alpha: 0.5) : colors.edge,
            width: 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  LucideIcons.calendar,
                  size: 12.5,
                  color: isToday ? colors.accent : colors.faint,
                ),
                const SizedBox(width: 5.0),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(
                      color: isToday ? colors.accent : colors.faint,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isToday) ...[
                  const SizedBox(width: 5.0),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.0,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent,
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Text(
                      'Hari ini',
                      style: typography.caption.copyWith(
                        color: colors.paper,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 3.0),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu syarat kecil di bawah kolom nama — checklist yang berubah hijau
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
/// Sengaja netral — saat terpilih border menggelap ke `ink` dan muncul
/// centang tegas, **tanpa** latar hijau, supaya layar tetap bersih dan
/// fokus pada isian.
class _ModeOption extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeOption({
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: 14.0,
        ),
        decoration: BoxDecoration(
          color: colors.paper,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20.0,
              color: isSelected ? colors.ink : colors.muted,
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 15.0,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    description,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            _SelectionMark(isSelected: isSelected),
          ],
        ),
      ),
    );
  }
}

/// Penanda pilihan: lingkaran kosong, atau lingkaran gelap berisi centang.
class _SelectionMark extends StatelessWidget {
  final bool isSelected;

  const _SelectionMark({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 22.0,
      height: 22.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isSelected ? colors.ink : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? colors.ink : colors.edge,
          width: 1.5,
        ),
      ),
      child: isSelected
          ? Icon(LucideIcons.check, size: 13.0, color: colors.paper)
          : const SizedBox.shrink(),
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
      style: typography.caption.copyWith(
        color: colors.muted,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Pemilih rentang bacaan **inline** di dalam form — tanpa bottom sheet.
///
/// Tab bar gaya pil (sama seperti layar rencana) di atas, lalu isi yang
/// menyesuaikan langsung di bawahnya: keterangan singkat, stepper juz, atau
/// picker surah dengan pencarian. Semua terlihat sebagai satu blok form tenang.
class _RangeInlinePicker extends StatelessWidget {
  final _RangeMode mode;
  final ValueChanged<_RangeMode> onModeChanged;
  final TextEditingController juzController;
  final int juzValue;
  final ValueChanged<int> onJuzChanged;
  final SurahModel selectedSurah;
  final bool isPickingSurah;
  final VoidCallback onToggleSurahPicker;
  final TextEditingController surahSearchController;
  final String surahQuery;
  final ValueChanged<String> onSurahQueryChanged;
  final ValueChanged<SurahModel> onSurahSelected;

  const _RangeInlinePicker({
    required this.mode,
    required this.onModeChanged,
    required this.juzController,
    required this.juzValue,
    required this.onJuzChanged,
    required this.selectedSurah,
    required this.isPickingSurah,
    required this.onToggleSurahPicker,
    required this.surahSearchController,
    required this.surahQuery,
    required this.onSurahQueryChanged,
    required this.onSurahSelected,
  });

  /// Urutan label mengikuti urutan [_RangeMode] — dipakai oleh [QfTabBar].
  static const List<String> _labels = [
    'Khatam penuh',
    'Dari Juz',
    'Dari Surah',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tab bar pil — seragam dengan layar rencana individu.
        QfTabBar(
          labels: _labels,
          selectedIndex: mode.index,
          onChanged: (index) => onModeChanged(_RangeMode.values[index]),
        ),

        const SizedBox(height: QurafySpacing.space3),

        // Isi menyesuaikan bentuk terpilih — langsung terlihat, tanpa sheet.
        switch (mode) {
          _RangeMode.full => _RangeHint(
            icon: LucideIcons.bookOpen,
            text: 'Seluruh 30 juz, porsi dibagi otomatis ke semua anggota.',
            colors: colors,
            typography: typography,
          ),
          _RangeMode.juz => Row(
            children: [
              Expanded(
                child: Text(
                  'Juz awal',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              QfStepperField(
                controller: juzController,
                value: juzValue,
                min: 1,
                max: 30,
                onChanged: onJuzChanged,
              ),
            ],
          ),
          _RangeMode.surah => _SurahInlinePicker(
            selected: selectedSurah,
            isPicking: isPickingSurah,
            onToggle: onToggleSurahPicker,
            searchController: surahSearchController,
            query: surahQuery,
            onQueryChanged: onSurahQueryChanged,
            onSelected: onSurahSelected,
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

/// Pemilih surah inline dengan mode lipat.
///
/// Tertutup (default): hanya baris surah terpilih + tombol "Pilih surah" /
/// "Ganti". Ketuk tombol → container picker (field cari + daftar) mengembang.
/// Setelah surah dipilih, container menutup sendiri dan kembali ke baris ringkas.
class _SurahInlinePicker extends StatelessWidget {
  final SurahModel selected;
  final bool isPicking;
  final VoidCallback onToggle;
  final TextEditingController searchController;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<SurahModel> onSelected;

  const _SurahInlinePicker({
    required this.selected,
    required this.isPicking,
    required this.onToggle,
    required this.searchController,
    required this.query,
    required this.onQueryChanged,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Pencarian longgar: abaikan tanda hubung/spasi & besar-kecil huruf, jadi
    // "al fatiha" pun cocok dengan "Al-Fatihah". Nomor surah juga bisa dicari.
    final q = normalizeForSearch(query);
    final filtered = quranSurahs.where((surah) {
      if (q.isEmpty) return true;
      return surah.number.toString() == query.trim() ||
          matchesQuery(surah.name, query) ||
          matchesQuery(surah.translation, query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Baris surah terpilih + tombol buka/tutup picker.
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space3,
            vertical: 10.0,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: colors.edge, width: 1.0),
          ),
          child: Row(
            children: [
              Container(
                width: 32.0,
                height: 32.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(9.0),
                ),
                child: Text(
                  '${selected.number}',
                  style: typography.label.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.0,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selected.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.0,
                      ),
                    ),
                    Text(
                      'Mulai ayat 1 · ${selected.totalVerses} ayat',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 6.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(9.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isPicking ? 'Tutup' : 'Pilih surah',
                        style: typography.caption.copyWith(
                          color: colors.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      Icon(
                        isPicking
                            ? LucideIcons.chevronUp
                            : LucideIcons.chevronDown,
                        size: 15.0,
                        color: colors.ink,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Container picker — hanya saat terbuka.
        if (isPicking) ...[
          const SizedBox(height: QurafySpacing.space2),
          TextField(
            controller: searchController,
            onChanged: onQueryChanged,
            textInputAction: TextInputAction.search,
            style: typography.body.copyWith(color: colors.ink, fontSize: 14.5),
            decoration: InputDecoration(
              hintText: 'Cari surah (nama atau nomor)',
              hintStyle: TextStyle(color: colors.faint, fontSize: 14.0),
              prefixIcon: Icon(
                LucideIcons.search,
                size: 18.0,
                color: colors.muted,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 42.0,
                minHeight: 42.0,
              ),
              filled: true,
              fillColor: colors.edgeSoft,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: QurafySpacing.space2),

          // Hasil — kotak mengecil mengikuti jumlah item, dibatasi 200px agar
          // daftar panjang tetap menggulir di dalam kotak.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200.0),
            child: Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: colors.edge, width: 1.0),
              ),
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14.0),
                      child: Center(
                        child: Text(
                          'Surah tidak ditemukan.',
                          style: typography.body.copyWith(
                            color: colors.muted,
                            fontSize: 13.0,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          Container(height: 1.0, color: colors.edgeSoft),
                      itemBuilder: (_, index) {
                        final surah = filtered[index];
                        final isSelected = surah.number == selected.number;
                        return GestureDetector(
                          onTap: () => onSelected(surah),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: QurafySpacing.space3,
                              vertical: 10.0,
                            ),
                            color: isSelected ? colors.edgeSoft : null,
                            child: Row(
                              children: [
                                Container(
                                  width: 30.0,
                                  height: 30.0,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colors.ink
                                        : colors.edgeSoft,
                                    borderRadius: BorderRadius.circular(8.0),
                                  ),
                                  child: Text(
                                    '${surah.number}',
                                    style: typography.label.copyWith(
                                      color: isSelected
                                          ? colors.paper
                                          : colors.ink,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: QurafySpacing.space3),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        surah.name,
                                        style: typography.body.copyWith(
                                          color: colors.ink,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        '${surah.translation} • '
                                        '${surah.totalVerses} ayat',
                                        style: typography.caption.copyWith(
                                          color: colors.muted,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  surah.arabicName,
                                  style: typography.arabic.copyWith(
                                    fontSize: 16.0,
                                    color: colors.ink,
                                    height: 1.2,
                                  ),
                                  textDirection: TextDirection.rtl,
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: QurafySpacing.space2),
                                  Icon(
                                    LucideIcons.check,
                                    size: 16.0,
                                    color: colors.ink,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ],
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
                      child: _buildStack(colors, typography, t),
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
              '$count diundang',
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
                        fontWeight: FontWeight.w600,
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
            GroupMemberAvatar(member: _asMember(user), size: 36.0),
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

    final totalPeople = invited.length + 1; // Pembuat + yang diundang.

    return _SheetShell(
      title: 'Buat grup ini?',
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
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 20.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              _ConfirmRow(label: 'Mode', value: mode.label),
              const SizedBox(height: QurafySpacing.space3),
              _ConfirmRow(label: 'Mulai', value: _formatLong(startDate)),
              const SizedBox(height: QurafySpacing.space3),
              _ConfirmRow(label: 'Selesai', value: _formatLong(endDate)),
              if (range != null) ...[
                const SizedBox(height: QurafySpacing.space3),
                _ConfirmRow(label: 'Rentang target', value: range!),
              ],
              const SizedBox(height: QurafySpacing.space3),
              _ConfirmRow(
                label: 'Anggota',
                value: invited.isEmpty
                    ? 'Kamu dulu'
                    : '$totalPeople orang (termasuk kamu)',
              ),
              if (invited.isNotEmpty) ...[
                const SizedBox(height: QurafySpacing.space3),
                _ConfirmRow(
                  label: 'Masuk',
                  value: autoJoin
                      ? 'Otomatis, tanpa konfirmasi'
                      : 'Perlu konfirmasi anggota',
                ),
              ],
              if (invited.isNotEmpty) ...[
                const SizedBox(height: QurafySpacing.space3),
                _InvitedPreview(invited: invited),
              ],
              const SizedBox(height: QurafySpacing.space6),
              SizedBox(
                width: double.infinity,
                child: QfButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  variant: QfButtonVariant.dark,
                  size: QfButtonSize.lg,
                  label: 'Buat grup',
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              SizedBox(
                width: double.infinity,
                child: QfButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.lg,
                  label: 'Kembali ubah',
                ),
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
    final label = hiddenCount > 0 ? '$names, +$hiddenCount lainnya' : names;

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
