import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Kontrol angka ringkas: tombol `−` · kolom kecil · tombol `+`.
///
/// Dipakai untuk memilih satu bilangan dalam rentang [min]–[max] dengan cepat,
/// tanpa keyboard penuh. Nilai selalu dijaga di dalam rentang: tombol mati di
/// batas, dan angka yang diketik di luar rentang dikembalikan ke nilai valid
/// terakhir. Pola ini sebelumnya lokal di layar rencana; disatukan di sini.
class QfStepperField extends StatefulWidget {
  /// Pengendali teks kolom. Pemanggil yang menyimpan & membuangnya.
  final TextEditingController controller;

  /// Nilai valid saat ini.
  final int value;

  /// Batas bawah (inklusif).
  final int min;

  /// Batas atas (inklusif).
  final int max;

  /// Dipanggil setiap nilai valid berubah (lewat tombol maupun ketikan).
  final ValueChanged<int> onChanged;

  /// Menandai kolom dalam keadaan galat (border merah).
  final bool isError;

  /// Lebar kolom angka di tengah.
  final double fieldWidth;

  const QfStepperField({
    super.key,
    required this.controller,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.isError = false,
    this.fieldWidth = 58.0,
  }) : assert(min <= max, 'QfStepperField: min tidak boleh lebih dari max.');

  @override
  State<QfStepperField> createState() => _QfStepperFieldState();
}

class _QfStepperFieldState extends State<QfStepperField> {
  static const double _buttonSize = 36.0;

  @override
  void initState() {
    super.initState();
    // Pastikan kolom menampilkan nilai awal.
    widget.controller.text = '${widget.value}';
  }

  @override
  void didUpdateWidget(covariant QfStepperField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sinkronkan kolom bila nilai berubah dari luar (mis. direset pemanggil),
    // tetapi jangan ganggu saat pengguna sedang mengetik nilai yang sama.
    if (widget.value != oldWidget.value &&
        widget.controller.text != '${widget.value}') {
      widget.controller.text = '${widget.value}';
    }
  }

  void _step(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next == widget.value) return;
    widget.controller.text = '$next';
    widget.onChanged(next);
  }

  /// Ketikan bebas: clamp ke rentang. Di luar rentang → pulihkan nilai valid.
  void _onChanged(String raw) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return;
    if (parsed < widget.min || parsed > widget.max) {
      widget.controller.text = '${widget.value}';
      return;
    }
    if (parsed != widget.value) {
      widget.onChanged(parsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final borderColor = widget.isError ? colors.miss : colors.edgeSoft;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(
          icon: LucideIcons.minus,
          enabled: widget.value > widget.min,
          size: _buttonSize,
          onTap: () => _step(-1),
        ),
        const SizedBox(width: 6.0),
        SizedBox(
          width: widget.fieldWidth,
          height: _buttonSize,
          child: TextField(
            controller: widget.controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            onChanged: _onChanged,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.zero,
              filled: true,
              fillColor: colors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.0),
                borderSide: BorderSide(color: borderColor, width: 1.0),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.0),
                borderSide: BorderSide(color: borderColor, width: 1.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.0),
                borderSide: BorderSide(
                  color: widget.isError ? colors.miss : colors.accent,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6.0),
        _StepButton(
          icon: LucideIcons.plus,
          enabled: widget.value < widget.max,
          size: _buttonSize,
          onTap: () => _step(1),
        ),
      ],
    );
  }
}

/// Tombol bulat kotak `−`/`+` dengan keadaan aktif/mati.
class _StepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final double size;
  final VoidCallback onTap;

  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(10.0),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(color: colors.edgeSoft, width: 1.0),
        ),
        child: Icon(
          icon,
          size: 16.0,
          color: enabled ? colors.ink : colors.faint,
        ),
      ),
    );
  }
}
