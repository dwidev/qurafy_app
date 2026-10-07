import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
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
  DateTime _targetDate = DateTime.now().add(const Duration(days: 30));
  bool _showNameError = false;

  /// Rentang target grup: khatam penuh, mulai dari juz, atau mulai dari surah.
  _RangeMode _rangeMode = _RangeMode.full;

  /// Juz awal bila [_rangeMode] == [juz].
  int _startJuz = 1;

  /// Nomor surah awal bila [_rangeMode] == [surah]. Bacaan selalu mulai dari
  /// ayat 1 surah ini — pemilih ayat sengaja tidak ada.
  int _startSurah = 1;

  /// Apakah kolom nama sudah berisi teks — dipakai untuk checklist syarat yang
  /// berubah hijau begitu terpenuhi.
  bool _nameFilled = false;

  /// Pengguna yang sudah dipilih untuk diundang, terurut sesuai penambahan.
  final List<GroupUser> _invited = [];

  /// Aksi buat grup sedang berjalan.
  bool _isSubmitting = false;

  /// Pesan galat dari server saat pembuatan grup gagal, atau `null`.
  String? _submitError;

  static const List<String> _months = [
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

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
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

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _targetDate = picked);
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
  /// `range` — hanya nama, tanggal target, timezone, dan daftar undangan. Pilihan
  /// mode & rentang tetap ditampilkan di form (dan di ringkasan) agar alurnya
  /// tak berubah, tetapi belum dikirim ke server sampai kontrak mendukungnya.
  Future<void> _confirm(String name) async {
    final range = _rangeLabel;
    final approved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ConfirmSheet(
        name: name,
        mode: _mode,
        targetDate: _targetDate,
        range: range,
        invited: _invited,
      ),
    );
    if (approved != true || !mounted) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final targetDate =
        '${_targetDate.year.toString().padLeft(4, '0')}-'
        '${_targetDate.month.toString().padLeft(2, '0')}-'
        '${_targetDate.day.toString().padLeft(2, '0')}';

    // Timezone perangkat dikirim agar status porsi & label tanggal konsisten
    // (interceptor `X-Timezone` mengisi header; payload memuatnya juga).
    context.read<MyGroupBloc>().add(
      CreateGroupEvent(
        name: name,
        targetDate: targetDate,
        timezone: _deviceTimezone(),
        inviteUserIds: _invitedIds.toList(),
      ),
    );
  }

  /// Zona waktu perangkat saat ini (mis. `Asia/Jakarta`), atau `UTC`.
  String _deviceTimezone() {
    final offset = DateTime.now().timeZoneOffset;
    return offset == Duration.zero ? 'UTC' : DateTime.now().timeZoneName;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
            const SizedBox(height: QurafySpacing.space6),

            const _Hairline(),
            const SizedBox(height: QurafySpacing.space6),

            const _SectionLabel('Nama grup'),
            const SizedBox(height: QurafySpacing.space2),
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
                hint: 'Mis. Khatam Keluarga',
                hasError: _showNameError,
              ),
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 15.0,
              ),
            ),

            // Syarat terpenuhi: checklist kecil yang berubah hijau saat nama diisi.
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

            // Error saat menekan "Buat grup" tanpa mengisi nama: banner jelas.
            if (_showNameError) ...[
              const SizedBox(height: QurafySpacing.space2),
              Container(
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
                    const Icon(
                      LucideIcons.alertCircle,
                      size: 16.0,
                      color: _errorBorder,
                    ),
                    const SizedBox(width: QurafySpacing.space2),
                    Expanded(
                      child: Text(
                        'Nama grup tidak boleh kosong.',
                        style: typography.body.copyWith(
                          color: _errorBorder,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: QurafySpacing.space6),
            const _Hairline(),
            const SizedBox(height: QurafySpacing.space6),

            const _SectionLabel('Cara membaca'),
            const SizedBox(height: QurafySpacing.space3),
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
            const SizedBox(height: QurafySpacing.space3),

            // Konteks ringkas: satu khatam sama dengan 30 juz, 114 surah.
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
                    'Satu khatam berarti 30 juz, 114 surah. Mode tidak bisa diubah '
                    'setelah grup dibuat.',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: QurafySpacing.space6),
            const _Hairline(),
            const SizedBox(height: QurafySpacing.space6),

            const _SectionLabel('Target'),
            const SizedBox(height: QurafySpacing.space3),
            _FieldRow(
              icon: LucideIcons.calendar,
              label: 'Tanggal target',
              value:
                  '${_targetDate.day} ${_months[_targetDate.month - 1]} ${_targetDate.year}',
              onTap: _pickTargetDate,
            ),

            // Rentang target tampil untuk kedua mode. Bukan teks bebas: pengguna
            // memilih bentuk bacaan, lalu (bila perlu) hanya Juz atau Surah.
            const SizedBox(height: QurafySpacing.space4),
            const _FieldLabel('Rentang bacaan'),
            const SizedBox(height: QurafySpacing.space2),
            _RangeModeSelector(
              mode: _rangeMode,
              onChanged: (mode) => setState(() => _rangeMode = mode),
            ),

            if (_rangeMode == _RangeMode.juz) ...[
              const SizedBox(height: QurafySpacing.space3),
              _JuzPickerRow(
                selected: _startJuz,
                onSelected: (juz) => setState(() => _startJuz = juz),
              ),
            ],

            if (_rangeMode == _RangeMode.surah) ...[
              const SizedBox(height: QurafySpacing.space3),
              _SurahPickerRow(
                surah: _startSurahModel,
                onTap: () async {
                  final picked = await showModalBottomSheet<SurahModel>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) =>
                        _SurahPickerSheet(initialSurahNumber: _startSurah),
                  );
                  if (picked != null) {
                    setState(() => _startSurah = picked.number);
                  }
                },
              ),
            ],

            const SizedBox(height: QurafySpacing.space6),
            const _Hairline(),
            const SizedBox(height: QurafySpacing.space6),

            const _SectionLabel('Anggota'),
            const SizedBox(height: QurafySpacing.space1),
            Text(
              'Kamu otomatis jadi host. Cari nama untuk menambah anggota lain — '
              'bisa juga menyusul lewat kode undangan nanti.',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),
            TextField(
              key: const Key('createGroup.searchField'),
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: _inputDecoration(colors, hint: 'Cari nama pengguna')
                  .copyWith(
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

            // Peserta terpilih — tumpukan avatar yang bisa diketuk untuk
            // menyebar jadi chip (lihat nama + lepas satu per satu).
            if (_invited.isNotEmpty) ...[
              const SizedBox(height: QurafySpacing.space3),
              _InvitedStack(members: _invited, onRemove: _uninvite),
            ],

            // Hasil pencarian — dari UserSearchBloc. Pengguna yang sudah dipilih
            // disaring keluar agar tidak tampil dobel.
            BlocBuilder<UserSearchBloc, UserSearchState>(
              builder: (context, searchState) {
                if (searchState.status == UserSearchStatus.idle) {
                  return const SizedBox.shrink();
                }
                if (searchState.status == UserSearchStatus.loading) {
                  // Kerangka baris hasil (avatar + nama + tombol tambah) —
                  // bukan spinner, supaya tata letak tak meloncat saat data tiba.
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
                      _SearchResultTile(user: user, onAdd: () => _invite(user)),
                  ],
                );
              },
            ),

            // Galat saat pembuatan grup gagal.
            if (_submitError != null) ...[
              const SizedBox(height: QurafySpacing.space2),
              Container(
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
                    const Icon(
                      LucideIcons.alertCircle,
                      size: 16.0,
                      color: _errorBorder,
                    ),
                    const SizedBox(width: QurafySpacing.space2),
                    Expanded(
                      child: Text(
                        _submitError!,
                        style: typography.body.copyWith(
                          color: _errorBorder,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: QurafySpacing.space8),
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

/// Garis pemisah setipis mungkin antar bagian form.
///
/// Dipakai sebagai satu-satunya pembatas visual — tanpa kartu, tanpa warna.
class _Hairline extends StatelessWidget {
  const _Hairline();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1.0, color: context.colors.edgeSoft);
  }
}

/// Label section: tenang, huruf kecil, huruf besar semua.
///
/// Bukan judul field tebal — hanya penanda bagian agar mata bisa melompat.
class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return Text(
      text.toUpperCase(),
      style: typography.caption.copyWith(
        color: colors.faint,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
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

/// Baris field seragam: kotak ikon · label kecil + nilai · aksi kanan.
///
/// Menyatukan pola tanggal, rentang, dan sejenisnya dengan bahasa visual yang
/// sama, sehingga form terasa konsisten tanpa perlu kartu terpisah.
class _FieldRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  const _FieldRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final hasValue = value != null && value!.trim().isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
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
            Container(
              width: 34.0,
              height: 34.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Icon(icon, size: 17.0, color: colors.muted),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 1.0),
                  Text(
                    hasValue ? value! : '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      color: hasValue ? colors.ink : colors.faint,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Icon(LucideIcons.chevronDown, size: 16.0, color: colors.faint),
          ],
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
      style: typography.caption.copyWith(
        color: colors.muted,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Pemilih bentuk rentang bacaan: khatam penuh / dari juz / dari surah.
///
/// Satu segmented control ramping (bukan tiga tombol kotak besar): segmen aktif
/// ditandai latar `ink` + teks terang, sisanya tenang dengan teks `muted`.
/// Tanpa warna hijau supaya tidak menyita perhatian dari isian.
class _RangeModeSelector extends StatelessWidget {
  final _RangeMode mode;
  final ValueChanged<_RangeMode> onChanged;

  const _RangeModeSelector({required this.mode, required this.onChanged});

  static const Map<_RangeMode, String> _labels = {
    _RangeMode.full: 'Khatam penuh',
    _RangeMode.juz: 'Dari Juz',
    _RangeMode.surah: 'Dari Surah',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        children: [
          for (final entry in _labels.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(entry.key),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeInOut,
                  height: 34.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: mode == entry.key ? colors.ink : Colors.transparent,
                    borderRadius: BorderRadius.circular(9.0),
                  ),
                  child: Text(
                    entry.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      color: mode == entry.key ? colors.paper : colors.muted,
                      fontSize: 12.5,
                      fontWeight: mode == entry.key
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pemilih juz awal 1–30 dalam baris yang bisa digulir mendatar.
class _JuzPickerRow extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;

  const _JuzPickerRow({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SizedBox(
      height: 38.0,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: 30,
        separatorBuilder: (_, _) => const SizedBox(width: QurafySpacing.space2),
        itemBuilder: (_, index) {
          final juz = index + 1;
          final isSelected = selected == juz;
          return GestureDetector(
            onTap: () => onSelected(juz),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 40.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? colors.ink : colors.paper,
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(
                  color: isSelected ? colors.ink : colors.edge,
                  width: 1.0,
                ),
              ),
              child: Text(
                '$juz',
                style: typography.body.copyWith(
                  color: isSelected ? colors.paper : colors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Kartu pemilih surah awal — menampilkan surah terpilih, membuka sheet
/// pencarian saat diketuk. Bacaan selalu mulai dari ayat 1 surah ini.
class _SurahPickerRow extends StatelessWidget {
  final SurahModel surah;
  final VoidCallback onTap;

  const _SurahPickerRow({required this.surah, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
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
            Container(
              width: 34.0,
              height: 34.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Text(
                '${surah.number}',
                style: typography.label.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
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
                    surah.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 1.0),
                  Text(
                    'Mulai ayat 1 · ${surah.totalVerses} ayat',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Icon(LucideIcons.chevronDown, size: 16.0, color: colors.faint),
          ],
        ),
      ),
    );
  }
}

/// Sheet pencarian & pemilih surah awal.
///
/// Menyalin pola sheet yang sama di layar Rencana Khatam: pencarian nama/nomor,
/// daftar menggulir, dan baris terpilih ditandai. Tidak ada pemilih ayat —
/// pemilihan surah selalu berarti mulai dari ayat 1.
class _SurahPickerSheet extends StatefulWidget {
  final int initialSurahNumber;

  const _SurahPickerSheet({required this.initialSurahNumber});

  @override
  State<_SurahPickerSheet> createState() => _SurahPickerSheetState();
}

class _SurahPickerSheetState extends State<_SurahPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final filtered = quranSurahs.where((surah) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase().trim();
      return surah.number.toString() == q ||
          surah.name.toLowerCase().contains(q) ||
          surah.translation.toLowerCase().contains(q);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20.0),
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                  vertical: 10.0,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 36.0,
                      height: 4.0,
                      decoration: BoxDecoration(
                        color: colors.edge,
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pilih surah awal',
                          style: typography.heading.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
                            fontSize: 17.0,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: colors.edgeSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              LucideIcons.x,
                              color: colors.ink,
                              size: 18.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(height: 1.0, color: colors.edgeSoft),
              Padding(
                padding: const EdgeInsets.all(QurafySpacing.space4),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  style: typography.body.copyWith(color: colors.ink),
                  decoration: InputDecoration(
                    hintText: 'Cari surah (nama atau nomor)',
                    hintStyle: TextStyle(color: colors.faint, fontSize: 14.5),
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
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'Surah tidak ditemukan.',
                          style: typography.body.copyWith(color: colors.muted),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            Container(height: 1.0, color: colors.edgeSoft),
                        itemBuilder: (_, index) {
                          final surah = filtered[index];
                          final isSelected =
                              surah.number == widget.initialSurahNumber;
                          return GestureDetector(
                            onTap: () => Navigator.pop(context, surah),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: QurafySpacing.space4,
                                vertical: 12.0,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32.0,
                                    height: 32.0,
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
                                        fontSize: 12.0,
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
                                          ),
                                        ),
                                        Text(
                                          '${surah.translation} • '
                                          '${surah.totalVerses} ayat',
                                          style: typography.caption.copyWith(
                                            color: colors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    surah.arabicName,
                                    style: typography.arabic.copyWith(
                                      fontSize: 18.0,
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
            ],
          ),
        );
      },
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
/// Ringkasan ringkas: nama, mode, tanggal target, rentang, jumlah anggota, dan
/// siapa saja yang diundang — lalu satu tombol tegas.
class _ConfirmSheet extends StatelessWidget {
  final String name;
  final KhatamGroupMode mode;
  final DateTime targetDate;
  final String? range;
  final List<GroupUser> invited;

  const _ConfirmSheet({
    required this.name,
    required this.mode,
    required this.targetDate,
    required this.range,
    required this.invited,
  });

  static const List<String> _months = [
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final dateLabel =
        '${targetDate.day} ${_months[targetDate.month - 1]} ${targetDate.year}';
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
              _ConfirmRow(label: 'Tanggal target', value: dateLabel),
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
