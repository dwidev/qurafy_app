import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_text_field.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_step_button.dart';

/// Baris stepper angka untuk form: label di kiri, `−` / kolom angka / `+` di
/// kanan, dengan satu baris keterangan kecil di bawahnya.
///
/// Ini bentuk baku stepper Qurafy. Semua layar yang meminta satu bilangan
/// (nomor ayat, nomor halaman, target harian) memakai widget ini supaya lebar
/// kolom, tinggi tombol, dan jarak antarelemen tidak berbeda-beda per halaman.
///
/// Widget ini hanya **tampilan**: pemanggil memegang nilai dan menghitung
/// langkah lewat [onDecrement] / [onIncrement]. Itu perlu karena tiap layar
/// punya aturan sendiri (mis. target habit boleh naik tanpa batas, sedangkan
/// nomor juz berhenti di 30). Isi [min] / [max] bila rentangnya tetap — widget
/// lalu ikut memakukan ketikan dan mematikan tombol di batas.
class QfStepperRow extends StatelessWidget {
  final String label;
  final String helper;
  final TextEditingController controller;

  /// Tombol `−` dapat ditekan.
  final bool canDecrement;

  /// Tombol `+` dapat ditekan.
  final bool canIncrement;

  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<String>? onChanged;

  /// Petunjuk saat kolom kosong.
  final String? hint;

  /// Batasi masukan hanya angka. Default aktif — stepper angka tidak pernah
  /// menerima huruf, dan mengetik bebas hanya akan ditolak diam-diam.
  final bool digitsOnly;

  /// Batas bawah & atas nilai (inklusif). Opsional.
  ///
  /// Bila diisi, widget ini ikut memakukan nilai yang diketik ke dalam rentang
  /// — jadi pemanggil tidak perlu meng-clamp sendiri dan tombol `−`/`+` bisa
  /// diturunkan otomatis. Cukup isi [onChanged] sebagai pemberitahu nilai sah.
  final int? min;
  final int? max;

  const QfStepperRow({
    super.key,
    required this.label,
    required this.helper,
    required this.controller,
    required this.canDecrement,
    required this.canIncrement,
    required this.onDecrement,
    required this.onIncrement,
    this.onChanged,
    this.hint,
    this.digitsOnly = true,
    this.min,
    this.max,
  });

  /// Lebar kolom angka. Sama untuk semua stepper agar deretan kontrol di
  /// berbagai layar tidak terlihat berbeda ukuran.
  static const double fieldWidth = 58.0;

  /// Pakukan ketikan ke rentang [min]–[max] bila batas diisi.
  ///
  /// Tanpa ini, pengguna bisa mengetik "99" pada kolom juz 1–30 dan nilai
  /// terkirim di luar rentang.
  void _handleChanged(String raw) {
    if (min != null || max != null) {
      final parsed = int.tryParse(raw);
      if (parsed != null) {
        final clamped = parsed.clamp(min ?? parsed, max ?? parsed);
        if ('$clamped' != raw) {
          controller.text = '$clamped';
          controller.selection = TextSelection.collapsed(
            offset: '$clamped'.length,
          );
        }
        onChanged?.call('$clamped');
        return;
      }
    }
    onChanged?.call(raw);
  }

  /// Tombol `−`/`+` ikut mati di batas saat [min]/[max] diisi.
  bool get _effectiveCanDecrement {
    if (min == null) return canDecrement;
    final current = int.tryParse(controller.text.trim());
    return current == null ? canDecrement : current > min!;
  }

  bool get _effectiveCanIncrement {
    if (max == null) return canIncrement;
    final current = int.tryParse(controller.text.trim());
    return current == null ? canIncrement : current < max!;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            QfStepButton(
              icon: LucideIcons.minus,
              enabled: _effectiveCanDecrement,
              onTap: onDecrement,
            ),
            const SizedBox(width: 6.0),
            SizedBox(
              width: fieldWidth,
              child: QfTextField(
                controller: controller,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                onChanged: _handleChanged,
                hint: hint,
                inputFormatters: digitsOnly
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w500,
                ),
                // Kolom angka setinggi tombol stepper di sebelahnya, jadi jarak
                // bawaan QfTextField dirapatkan agar tidak meluber.
                contentPadding: const EdgeInsets.symmetric(vertical: 8.0),
              ),
            ),
            const SizedBox(width: 6.0),
            QfStepButton(
              icon: LucideIcons.plus,
              enabled: _effectiveCanIncrement,
              onTap: onIncrement,
            ),
          ],
        ),
        if (helper.isNotEmpty) ...[
          const SizedBox(height: 4.0),
          Text(
            helper,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.5,
            ),
          ),
        ],
      ],
    );
  }
}

/// Bidang teks dengan permukaan isian standar, untuk isian pendek yang berdiri
/// sebaris dengan kontrol lain.
///
/// Diekspos agar layar tidak perlu menyalin `QfFieldSurface` + `QfTextField`
/// hanya untuk satu kolom kecil (mis. kolom satuan).
class QfInlineField extends StatelessWidget {
  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final TextStyle? style;

  const QfInlineField({
    super.key,
    required this.controller,
    this.hint,
    this.onChanged,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfTextField(
      controller: controller,
      hint: hint,
      onChanged: onChanged,
      style:
          style ?? typography.body.copyWith(color: colors.ink, fontSize: 13.5),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 10.0,
        vertical: 12.0,
      ),
    );
  }
}
