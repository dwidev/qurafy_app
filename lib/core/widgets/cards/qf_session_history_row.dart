import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Baris ringkasan riwayat sesi pada kartu jadwal gelap — dipakai Khatam
/// personal dan Khatam Bareng.
///
/// Hanya tampilan: pemanggil yang menyusun [label] (jumlah sesi, durasi, posisi
/// terakhir) dan menentukan aksi lewat [onTap]. `onTap` null membuat baris
/// tetap tampil sebagai informasi tanpa affordance ketuk.
class QfSessionHistoryRow extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const QfSessionHistoryRow({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.history,
                    size: 14,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 11.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 13,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
