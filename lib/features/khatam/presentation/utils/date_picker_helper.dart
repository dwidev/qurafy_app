import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';

/// Membuka [showDatePicker] dengan warna aplikasi.
///
/// Tiga bottom sheet khatam dulu memanggil `showDatePicker` tanpa theme,
/// sehingga kalender tampil biru bawaan Material di tengah UI hijau. Helper ini
/// menyatukan pemanggilannya supaya semua layar rencana konsisten.
Future<DateTime?> pickPlanDate(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: context.colors.accent,
            onPrimary: context.colors.onAccent,
            surface: context.colors.surface,
            onSurface: context.colors.ink,
          ),
        ),
        child: child!,
      );
    },
  );
}
