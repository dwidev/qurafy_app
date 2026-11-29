import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_field_surface.dart';

/// Bidang teks standar Qurafy.
///
/// Menggantikan pola `TextField` + [InputDecoration] yang disalin di banyak
/// halaman. Aturannya satu: permukaan bergradasi lewat [QfFieldSurface], tanpa
/// border saat diam, dan garis fokus tipis berwarna `accent` — bukan `ink`
/// tebal.
class QfTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hint;
  final String? label;
  final TextStyle? style;

  /// Gaya placeholder. Default mengikuti ukuran teks isian biasa; isi bila
  /// field memakai ukuran teks khusus supaya hint tidak tampak mengecil.
  final TextStyle? hintStyle;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int? maxLength;
  final int? maxLines;
  final bool obscureText;
  final bool enabled;
  final bool autofocus;
  final TextAlign textAlign;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final EdgeInsetsGeometry contentPadding;

  /// Tampilkan penghitung karakter saat [maxLength] diset.
  ///
  /// Default mati: sebagian besar field Qurafy pendek dan penghitung hanya
  /// menambah derau di bawah garis. Nyalakan untuk catatan/alasan yang punya
  /// batas panjang nyata dan perlu disadari pengguna.
  final bool showCounter;

  /// Tandai field dalam keadaan galat: garis tepi `miss`.
  final bool isError;

  /// Matikan koreksi otomatis & saran kata.
  ///
  /// Dipakai untuk isian yang bukan bahasa alami — kode grup, kata konfirmasi
  /// penghapusan — di mana saran kata justru mengganggu.
  final bool disableSuggestions;

  const QfTextField({
    super.key,
    this.controller,
    this.hint,
    this.label,
    this.style,
    this.hintStyle,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
    this.maxLines = 1,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.textAlign = TextAlign.start,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.inputFormatters,
    this.focusNode,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 14.0,
      vertical: 14.0,
    ),
    this.showCounter = false,
    this.isError = false,
    this.disableSuggestions = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return QfFieldSurface(
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        autofocus: autofocus,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        maxLength: maxLength,
        maxLines: maxLines,
        obscureText: obscureText,
        autocorrect: !disableSuggestions,
        enableSuggestions: !disableSuggestions,
        textAlign: textAlign,
        inputFormatters: inputFormatters,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onTap: onTap,
        style:
            style ??
            typo.body.copyWith(
              color: colors.ink,
              fontSize: 15.0,
              fontWeight: FontWeight.w500,
            ),
        decoration: InputDecoration(
          hintText: hint,
          labelText: label,
          counterText: showCounter ? null : '',
          counterStyle: showCounter
              ? TextStyle(color: colors.faint, fontSize: 11.5)
              : null,
          filled: false,
          isDense: true,
          hintStyle:
              hintStyle ??
              TextStyle(
                color: colors.faint,
                fontSize: 15.0,
                fontWeight: FontWeight.w400,
              ),
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          contentPadding: contentPadding,
          // Gradasi dipasang oleh [QfFieldSurface], jadi dekorasi bawaan
          // dibiarkan kosong saat diam. Pengecualian: galat tetap digambar
          // walau field tidak difokus — kalau tidak, pengguna hanya tahu
          // setelah mengetuknya.
          enabledBorder: isError
              ? border(colors.danger)
              : border(Colors.transparent),
          disabledBorder: border(Colors.transparent),
          border: border(Colors.transparent),
          focusedBorder: border(
            isError
                ? colors.danger
                : colors.accent.withValues(
                    alpha: context.theme.brightness == Brightness.dark
                        ? 0.45
                        : 0.35,
                  ),
          ),
        ),
      ),
    );
  }

  /// Garis tepi: hanya muncul saat difokus, dan tetap setipis mungkin.
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(12.0)),
    borderSide: color == Colors.transparent
        ? BorderSide.none
        : BorderSide(color: color, width: 1.0),
  );
}
