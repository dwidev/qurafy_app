import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../l10n/khatam_group_labels.dart';

import '../../../domain/entities/khatam_relay_slot.dart';

import '../group_regenerate_button.dart';
import '../open_relay_info.dart';
import 'group_detail_primitives.dart';

/// Bilah geser berisi bagian-bagian yang belum dipegang siapa pun.
///
/// Sengaja bukan satu kartu besar: daftar bagian yang bisa diambil lebih enak
/// dilirik sebagai deret kartu kecil yang bisa digeser, lalu diketuk salah
/// satunya untuk mengambil. Tinggi tetap supaya semua kartu sejajar.
///
/// Saat digeser sampai ujung kanan, [onEndReached] dipanggil untuk memuat
/// halaman porsi terbuka berikutnya (`GET /relay-slots?status=open`, §3.20.4);
/// [isLoadingMore] menampilkan kartu spinner di ujung.
class OpenSlotsRail extends StatefulWidget {
  final List<KhatamRelaySlot> slots;
  final void Function(KhatamRelaySlot slot) onTake;
  final VoidCallback onEndReached;
  final bool isLoadingMore;

  const OpenSlotsRail({
    super.key,
    required this.slots,
    required this.onTake,
    required this.onEndReached,
    this.isLoadingMore = false,
  });

  @override
  State<OpenSlotsRail> createState() => _OpenSlotsRailState();
}

class _OpenSlotsRailState extends State<OpenSlotsRail> {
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

    // Tinggi bilah mengikuti skala teks sistem (aksesibilitas). Isi kartu
    // bertumpuk: label + rentang ayat + baris meta/tombol. Porsi **lintas
    // surah** ("Al-Ma'idah 91 – Al-An'am 3") menumpuk DUA nama Arab — inilah
    // konten tertinggi. `baseHeight` diset agar kasus itu pas, lalu diskala bila
    // pengguna memperbesar ukuran huruf (dibatasi 1.4 agar kartu tetap ringkas).
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.4);
    const baseHeight = 140.0;
    final railHeight = baseHeight * textScale;

    return SizedBox(
      height: railHeight,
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
            return const OpenSlotsLoadingCard();
          }
          final slot = widget.slots[i];
          return OpenSlotCard(slot: slot, onTake: () => widget.onTake(slot));
        },
      ),
    );
  }
}

/// Kartu penanda di ujung bilah "Bagian terbuka" saat halaman berikutnya sedang
/// dimuat — menjaga tinggi bilah tetap sama dengan kartu biasa.
class OpenSlotsLoadingCard extends StatelessWidget {
  const OpenSlotsLoadingCard({super.key});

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
class OpenSlotCard extends StatelessWidget {
  final KhatamRelaySlot slot;
  final VoidCallback onTake;

  const OpenSlotCard({super.key, required this.slot, required this.onTake});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final startTime = slot.timeRange.split('–').first.trim();
    final endTime = slot.timeRange.split('–').last.trim();
    final meta = slotMetaLine(context.l10n, slot, '');

    return SizedBox(
      // Lebar pas: cukup untuk rentang ayat + Arab berbaris, tapi tak selebar
      // layar — supaya kartu berikutnya tetap mengintip sebagai isyarat geser.
      width: 300.0,
      child: BlockCard(
        tone: BlockTone.light,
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
                  context.l10n.khatamGroupSlotMeta(
                    slot.dayNumber,
                    khatamGroupShortDate(context.l10n, slot.date),
                    startTime,
                    endTime,
                  ),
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
                VerseRangeRow(
                  range: slot.verseRange,
                  surah: slot.start?.surah,
                  endSurah: slot.end?.surah,
                  compact: true,
                ),
              ],
            ),
            // Baris bawah: meta di kiri (boleh 2 baris, semua bagian tampil),
            // tombol "Ambil" rapat di kanan. Tombol sengaja TANPA `Flexible`:
            // slot flex membuatnya berbagi ruang sisa dengan meta sehingga ada
            // celah mati di kanannya — `Expanded` pada meta saja sudah cukup
            // untuk mendorong tombol mentok ke tepi kanan kartu.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    meta.join(' · '),
                    maxLines: 2,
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
                          context.l10n.khatamGroupTake,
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

/// Kepala seksi "Bagian terbuka": label + jumlah `(N)` di kiri; tombol
/// "Susun ulang" + ikon info di kanan, sejajar pada baris yang sama.
///
/// Tombol "Susun ulang" memicu konfirmasi lalu regenerate (§3.20.6b) dan hanya
/// tampil bila [canRegenerate] `true` — nilai `canRegenerateRelay` dari server
/// (§3.20.3): host + grup berjalan + ada porsi terbuka di hari mendatang. Ikon
/// info ("i") membuka penjelasan singkat fitur tanpa menjalankan apa pun.
class OpenSlotsHeader extends StatelessWidget {
  final int count;

  /// Tampilkan tombol "Susun ulang" — datang utuh dari server
  /// (`canRegenerateRelay` §3.20.3), bukan dihitung klien.
  final bool canRegenerate;
  final bool isRegenerating;
  final VoidCallback onRegenerate;

  const OpenSlotsHeader({
    super.key,
    required this.count,
    required this.canRegenerate,
    required this.isRegenerating,
    required this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          context.l10n.khatamGroupOpenSlotsTitle(count),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontWeight: FontWeight.w600,
            fontSize: 13.0,
          ),
        ),
        const SizedBox(width: QurafySpacing.space1),
        InfoIconButton(onTap: () => showOpenRelayInfo(context)),
        Spacer(),
        if (canRegenerate) ...[
          const SizedBox(width: QurafySpacing.space2),
          RegenerateButton(loading: isRegenerating, onTap: onRegenerate),
        ],
      ],
    );
  }
}

/// Ikon info "i" polos — membuka penjelasan fitur saat diketuk.
class InfoIconButton extends StatelessWidget {
  final VoidCallback onTap;

  const InfoIconButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        // Target sentuh 32px, cukup untuk ikon kecil di kepala seksi.
        child: SizedBox(
          width: 20.0,
          height: 20.0,
          child: Icon(LucideIcons.info, size: 16.0, color: colors.accent),
        ),
      ),
    );
  }
}
