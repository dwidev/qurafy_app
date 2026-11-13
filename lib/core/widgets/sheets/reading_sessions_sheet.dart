import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../extensions/context_extension.dart';
import '../buttons/qf_button.dart';
import '../qf_skeleton.dart';
import 'reading_session_models.dart';

export 'reading_session_models.dart';

/// Sheet **"Riwayat Sesi Membaca"** — satu widget untuk Khatam personal dan
/// Khatam Bareng.
///
/// Sheet ini murni tampilan: ia tidak memanggil repository/use case dan tidak
/// tahu dari mana datanya berasal. Perbedaan antar-fitur berhenti di dua
/// parameter:
///
/// - [sessions] — daftar baris yang sudah dipetakan pemanggil ke
///   [ReadingSessionItem];
/// - [isLoading] / [isFailed] — keadaan permintaan, ditentukan pemanggil dari
///   BLoC-nya masing-masing.
///
/// Loyalitas pada satu bentuk ini disengaja: "lihat sesi" adalah pertanyaan
/// yang sama di kedua produk, jadi jawabannya tidak boleh terasa seperti dua
/// layar berbeda.
///
/// **Ringkasan vs daftar.** [summary] berasal dari data yang sudah dipegang
/// kartu (`sessionSummary` personal §3.5 / porsi §3.20.3), sehingga sheet
/// langsung berisi angka sebelum jaringan menjawab dan tetap berisi isi walau
/// daftar rinci gagal dimuat. [sessions] menyusul dari endpoint riwayat
/// (§3.11 personal, §3.20.22 grup).
class ReadingSessionsSheet extends StatelessWidget {
  /// Porsi/jadwal yang riwayatnya ditampilkan.
  final ReadingSessionSubject subject;

  /// Ringkasan kepala sheet — selalu tersedia dari kartu.
  final ReadingSessionSummary summary;

  /// Baris sesi rinci. `null` = belum dimuat (sheet menampilkan keadaan
  /// kosong yang sesuai [isLoading]/[isFailed]).
  final List<ReadingSessionItem>? sessions;

  /// Permintaan daftar rinci sedang berjalan.
  final bool isLoading;

  /// Permintaan daftar rinci gagal — dibedakan dari "memang belum ada sesi".
  final bool isFailed;

  /// Label tombol bawah. Pemanggil yang memutuskan (mis. "Lanjutkan Membaca"
  /// vs "Lihat Bacaan" untuk porsi yang sudah tuntas).
  final String actionLabel;

  /// Aksi tombol bawah setelah sheet ditutup. `null` → tombol tetap tampil
  /// tetapi hanya menutup sheet.
  final VoidCallback? onAction;

  const ReadingSessionsSheet({
    super.key,
    required this.subject,
    required this.summary,
    this.sessions,
    this.isLoading = false,
    this.isFailed = false,
    this.actionLabel = 'Lanjutkan Membaca',
    this.onAction,
  });

  /// Membuka sheet sebagai modal.
  ///
  /// Pemanggil yang bertanggung jawab memuat datanya (lewat BLoC/Cubit-nya) dan
  /// memegang state; sheet hanya merender. Karena itu sheet tidak punya
  /// `initState` — buka sheet setelah meminta data, lalu bangun ulang dengan
  /// nilai terbaru bila perlu.
  static Future<void> show(
    BuildContext context, {
    required ReadingSessionSubject subject,
    required ReadingSessionSummary summary,
    List<ReadingSessionItem>? sessions,
    bool isLoading = false,
    bool isFailed = false,
    String actionLabel = 'Lanjutkan Membaca',
    VoidCallback? onAction,
  }) {
    final colors = context.colors;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ReadingSessionsSheet(
        subject: subject,
        summary: summary,
        sessions: sessions,
        isLoading: isLoading,
        isFailed: isFailed,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final items = sessions ?? const <ReadingSessionItem>[];
    // Sebelum permintaan pertama selesai, `sessions` masih null dan `isLoading`
    // bisa belum sempat true (event BLoC masih antre). Tampilkan skeleton juga
    // pada keadaan itu supaya pesan "belum ada sesi" tidak berkedip.
    final showSkeleton = isLoading || (sessions == null && !isFailed);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Riwayat Sesi Membaca',
                          style: typography.heading.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 18.0,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Hari ke-${subject.dayNumber} • ${subject.title}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (summary.sessionCount > 0) ...[
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${summary.sessionCount} Sesi',
                        style: typography.caption.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.0,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.edgeSoft, width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SummaryItem(
                        label: 'TOTAL WAKTU',
                        value: '${summary.totalDurationMinutes} Menit',
                        icon: LucideIcons.clock,
                      ),
                    ),
                    Container(width: 1, height: 28, color: colors.edgeSoft),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: _SummaryItem(
                          label: 'TERAKHIR DIBACA',
                          value: summary.lastReadPositionText ?? '-',
                          icon: LucideIcons.bookOpen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'DAFTAR SESI',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  fontSize: 10.0,
                ),
              ),
              const SizedBox(height: 8),
              Flexible(child: _buildList(context, items, showSkeleton)),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: Duration(milliseconds: 500),
                child: showSkeleton
                    ? Offstage()
                    : items.isNotEmpty
                    ? QfButton(
                        onPressed: () {
                          Navigator.pop(context);
                          onAction?.call();
                        },
                        variant: QfButtonVariant.dark,
                        size: QfButtonSize.lg,
                        label: actionLabel,
                        expand: true,
                      )
                    : Offstage(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<ReadingSessionItem> items,
    bool showSkeleton,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    return AnimatedSwitcher(
      switchInCurve: Curves.easeIn,
      switchOutCurve: Curves.easeOut,
      duration: Duration(milliseconds: 500),
      child: showSkeleton
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  const _SessionTileSkeleton(),
                ],
              ],
            )
          : items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                isFailed
                    ? 'Riwayat sesi belum bisa dimuat. Coba lagi nanti.'
                    : 'Belum ada sesi membaca untuk jadwal ini.',
                textAlign: TextAlign.center,
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.0,
                ),
              ),
            )
          : ListView.separated(
              shrinkWrap: true,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _SessionTile(items[i]),
            ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 11, color: colors.muted),
            const SizedBox(width: 4),
            // Label "TERAKHIR DIBACA" harus bisa memangkas diri: pada lebar
            // sheet ponsel sempit ia lebih lebar dari kolomnya.
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.body.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}

/// Kerangka satu baris sesi saat daftar masih dimuat — bentuknya mengikuti
/// `_SessionTile` supaya tidak ada lompatan tata letak ketika data tiba.
class _SessionTileSkeleton extends StatelessWidget {
  const _SessionTileSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: const Row(
        children: [
          QfSkeleton(width: 28, height: 28, borderRadius: 8),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QfSkeleton(width: double.infinity, height: 11),
                SizedBox(height: 6),
                QfSkeleton(width: 120, height: 10),
              ],
            ),
          ),
          SizedBox(width: 8),
          QfSkeleton(width: 44, height: 20, borderRadius: 100),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final ReadingSessionItem session;

  const _SessionTile(this.session);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '#${session.sessionNumber}',
                style: typography.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 11.0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${session.startPositionText} → ${session.endPositionText}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  session.timeRange,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              '${session.durationMinutes} mnt',
              style: typography.caption.copyWith(
                color: colors.body,
                fontWeight: FontWeight.w600,
                fontSize: 10.5,
              ),
            ),
          ),
          if (session.onShare != null) ...[
            const SizedBox(width: 4),
            IconButton(
              onPressed: session.onShare,
              tooltip: 'Bagikan sesi',
              icon: Icon(LucideIcons.share2, size: 16, color: colors.muted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 30, height: 30),
            ),
          ],
        ],
      ),
    );
  }
}
