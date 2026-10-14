import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/data/quran_data.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/utils/search_text.dart';

/// Pemilih surah **inline** dengan mode lipat — dipakai lintas layar.
///
/// Tertutup (default): hanya baris surah terpilih + tombol "Pilih surah" /
/// "Tutup". Ketuk tombol → container picker (field cari + daftar) mengembang
/// tepat di bawah baris ringkas. Setelah surah dipilih, container menutup
/// sendiri dan kembali ke baris ringkas.
///
/// Murni presentasional: widget ini hanya tahu surah terpilih ([selected]) dan
/// memanggil [onSelected] saat pengguna memilih — ia tidak menyimpan pilihan
/// atau berurusan dengan domain apa pun. State buka/tutup dan kueri pencarian
/// dikelola sendiri di dalam.
class QfSurahInlinePicker extends StatefulWidget {
  /// Surah yang sedang terpilih; ditampilkan di baris ringkas.
  final SurahModel selected;

  /// Dipanggil saat pengguna memilih surah dari daftar.
  final ValueChanged<SurahModel> onSelected;

  /// Subteks di bawah nama surah pada baris ringkas. Bila `null`, dipakai
  /// "Mulai ayat 1 · N ayat".
  final String? subtitle;

  /// Batas tinggi kotak hasil pencarian, agar daftar panjang tetap menggulir.
  final double maxListHeight;

  const QfSurahInlinePicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.subtitle,
    this.maxListHeight = 200.0,
  });

  @override
  State<QfSurahInlinePicker> createState() => _QfSurahInlinePickerState();
}

class _QfSurahInlinePickerState extends State<QfSurahInlinePicker> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  /// Apakah container picker sedang terbuka.
  bool _isPicking = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Buka/tutup picker — selalu mulai dari pencarian bersih agar daftar penuh
  /// terlihat, bukan sisa kueri sebelumnya.
  void _toggle() {
    setState(() {
      _isPicking = !_isPicking;
      _query = '';
      _searchController.clear();
    });
  }

  void _select(SurahModel surah) {
    widget.onSelected(surah);
    // Pilih selesai → tutup container dan bersihkan pencarian.
    setState(() {
      _isPicking = false;
      _query = '';
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Pencarian longgar: abaikan tanda hubung/spasi & besar-kecil huruf, jadi
    // "al fatiha" pun cocok dengan "Al-Fatihah". Nomor surah juga bisa dicari.
    final q = normalizeForSearch(_query);
    final filtered = quranSurahs.where((surah) {
      if (q.isEmpty) return true;
      return surah.number.toString() == _query.trim() ||
          matchesQuery(surah.name, _query) ||
          matchesQuery(surah.translation, _query);
    }).toList();

    final subtitle =
        widget.subtitle ?? 'Mulai ayat 1 · ${widget.selected.totalVerses} ayat';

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
                  '${widget.selected.number}',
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
                      widget.selected.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.0,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                onTap: _toggle,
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
                        _isPicking ? 'Tutup' : 'Pilih surah',
                        style: typography.caption.copyWith(
                          color: colors.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      Icon(
                        _isPicking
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
        if (_isPicking) ...[
          const SizedBox(height: QurafySpacing.space2),
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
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

          // Hasil — kotak mengecil mengikuti jumlah item, dibatasi [maxListHeight]
          // agar daftar panjang tetap menggulir di dalam kotak.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.maxListHeight),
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
                        final isSelected =
                            surah.number == widget.selected.number;
                        return _SurahRow(
                          surah: surah,
                          isSelected: isSelected,
                          onTap: () => _select(surah),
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

/// Satu baris hasil: nomor · nama + terjemahan · nama Arab · centang bila aktif.
class _SurahRow extends StatelessWidget {
  final SurahModel surah;
  final bool isSelected;
  final VoidCallback onTap;

  const _SurahRow({
    required this.surah,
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
                color: isSelected ? colors.ink : colors.edgeSoft,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Text(
                '${surah.number}',
                style: typography.label.copyWith(
                  color: isSelected ? colors.paper : colors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    '${surah.translation} • ${surah.totalVerses} ayat',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
              Icon(LucideIcons.check, size: 16.0, color: colors.ink),
            ],
          ],
        ),
      ),
    );
  }
}
