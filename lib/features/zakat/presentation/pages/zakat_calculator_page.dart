import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';

/// Layar kalkulator zakat: pilih jenis harta, isi nominal, lihat hasil.
///
/// Tanpa kartu pembungkus: judul, isian, dan angka hasil duduk langsung di atas
/// `paper` dengan satu garis pemisah tipis, mengikuti bahasa visual halaman
/// Kiblat.
///
/// Masih UI murni — hasil dan nisab belum dihitung.
///
/// shortcut: hasil zakat masih placeholder, pindahkan rumus 2,5% + nisab ke
/// usecase di `domain/` (beserta unit test) saat logika disambungkan.
class ZakatCalculatorPage extends StatefulWidget {
  const ZakatCalculatorPage({super.key});

  @override
  State<ZakatCalculatorPage> createState() => _ZakatCalculatorPageState();
}

class _ZakatCalculatorPageState extends State<ZakatCalculatorPage> {
  final TextEditingController _amount = TextEditingController();

  int _assetType = 0;

  static const List<String> _assetTypes = ['Tabungan', 'Emas', 'Penghasilan'];

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space1,
            QurafySpacing.space5,
            QurafySpacing.space6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
                onPressed: () => context.pop(),
              ),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                'Kalkulator Zakat',
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 24.0,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                'Zakat maal dari harta yang sudah mencapai nisab dan tersimpan '
                'selama satu tahun.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: QurafySpacing.space6),

              const QfSectionLabel('Jenis harta'),
              const SizedBox(height: QurafySpacing.space2),
              QfSegmentedTabs(
                labels: _assetTypes,
                selectedIndex: _assetType,
                height: 40.0,
                onChanged: (index) => setState(() => _assetType = index),
              ),
              const SizedBox(height: QurafySpacing.space6),

              const QfSectionLabel('Nilai harta'),
              const SizedBox(height: QurafySpacing.space2),
              QfTextField(
                controller: _amount,
                hint: '0',
                keyboardType: TextInputType.number,
                // Angka nominal sengaja sebesar judul: inilah isian utama
                // layar ini, bukan deretan form yang harus dibaca satu per satu.
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 28.0,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.5,
                ),
                hintStyle: typography.heading.copyWith(
                  color: colors.faint,
                  fontSize: 28.0,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.5,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space3,
                  vertical: QurafySpacing.space4,
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(
                    left: QurafySpacing.space3,
                    right: QurafySpacing.space2,
                  ),
                  child: Center(
                    widthFactor: 1.0,
                    child: Text(
                      'Rp',
                      style: typography.body.copyWith(
                        color: colors.muted,
                        fontSize: 16.0,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                'Masukkan total harta, bukan zakat yang ingin dibayar.',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space8),

              Divider(height: 1, thickness: 1, color: colors.edgeSoft),
              const SizedBox(height: QurafySpacing.space5),
              Text(
                'Zakat yang perlu dibayar',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'Rp',
                    style: typography.heading.copyWith(
                      color: colors.muted,
                      fontSize: 18.0,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  Text(
                    '—',
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontSize: 40.0,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -1.0,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space5),

              _MetaRow(label: 'Kadar zakat', value: '2,5%'),
              const SizedBox(height: QurafySpacing.space3),
              _MetaRow(label: 'Nisab', value: '85 gram emas'),
              const SizedBox(height: QurafySpacing.space6),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.info, size: 14.0, color: colors.faint),
                  const SizedBox(width: QurafySpacing.space2),
                  Expanded(
                    child: Text(
                      'Hasil hitung ini panduan, bukan pengganti keterangan '
                      'amil atau ustaz.',
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontSize: 11.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris informasi tanpa kartu: label tenang di kiri, nilai di kanan.
class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
