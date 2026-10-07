import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Tab bar pil dengan **indikator putih yang bergerak** di antara pilihan.
///
/// Pola ini sebelumnya ditulis ulang di layar rencana khatam; disatukan di sini
/// agar seragam & tinggal dipakai. Bentuknya: satu pil `edgeSoft`, dengan
/// penanda `surface` yang meluncur halus ke tab terpilih, dan teks yang
/// menebal/menggelap saat aktif.
///
/// Murni presentasional — widget ini hanya tahu daftar label dan indeks yang
/// sedang terpilih, bukan domain apa pun (juz/surah/halaman dsb).
class QfTabBar extends StatelessWidget {
  /// Label tiap tab, berurutan sesuai indeks.
  final List<String> labels;

  /// Indeks tab yang sedang aktif (0-based).
  final int selectedIndex;

  /// Dipanggil dengan indeks tab yang diketuk.
  final ValueChanged<int> onChanged;

  /// Tinggi pil. Daftar tab mengisi lebar yang tersedia secara merata.
  final double height;

  const QfTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.height = 40.0,
  }) : assert(labels.length > 0, 'QfTabBar butuh minimal satu label.');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      height: height,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / labels.length;
          final alignX = labels.length == 1
              ? 0.0
              : (selectedIndex / (labels.length - 1)) * 2 - 1;

          return Stack(
            children: [
              // Penanda putih yang meluncur ke tab aktif.
              AnimatedAlign(
                alignment: Alignment(alignX, 0.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeInOutCubic,
                child: Container(
                  width: tabWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                    border: Border.all(color: colors.edge, width: 1.0),
                  ),
                ),
              ),
              Row(
                children: List.generate(labels.length, (index) {
                  final isSelected = index == selectedIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(index),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: typography.label.copyWith(
                            fontSize: 12.0,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected ? colors.ink : colors.muted,
                          ),
                          child: Text(
                            labels[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}
