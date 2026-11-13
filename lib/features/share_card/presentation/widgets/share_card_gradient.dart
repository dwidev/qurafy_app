import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../share_card_data.dart';

/// Pasangan warna gradasi untuk [ShareCardGradient], memakai token tema aktif.
List<Color> shareCardGradientColors(
  ShareCardGradient gradient,
  QurafyColors colors,
) => switch (gradient) {
  ShareCardGradient.zamrud => [colors.accentDeep, colors.planSurfaceEnd],
  ShareCardGradient.malam => [colors.planSurfaceStart, colors.planSurfaceEnd],
  ShareCardGradient.daun => [colors.accentDeep, colors.planSurfaceStart],
  ShareCardGradient.hijau => [colors.accent, colors.accentDeep],
  ShareCardGradient.arang => [colors.planSurfaceEnd, colors.planSurfaceStart],
  // Varian lembut: bukan palet UI, hanya gradasi artwork kartu bagikan.
  ShareCardGradient.mawar => const [Color(0xFFFBCFE8), Color(0xFFF472B6)],
  ShareCardGradient.senja => const [Color(0xFFFDE68A), Color(0xFFFB923C)],
  ShareCardGradient.lavender => const [Color(0xFFE9D5FF), Color(0xFFA78BFA)],
  ShareCardGradient.krem => const [Color(0xFFFEF3C7), Color(0xFFFCD34D)],
  ShareCardGradient.samudra => const [Color(0xFF38BDF8), Color(0xFF0C4A6E)],
  ShareCardGradient.toska => const [Color(0xFF5EEAD4), Color(0xFF0F766E)],
  ShareCardGradient.indigo => const [Color(0xFF818CF8), Color(0xFF312E81)],
  ShareCardGradient.anggur => const [Color(0xFFA78BFA), Color(0xFF4C1D95)],
  ShareCardGradient.zaitun => const [Color(0xFFB5C99A), Color(0xFF4D6B3C)],
  ShareCardGradient.madu => const [Color(0xFFFCD34D), Color(0xFFB45309)],
  ShareCardGradient.kapas => const [Color(0xFFF8FAFC), Color(0xFFCBD5E1)],
};

/// Gradasi gelap memakai teks putih; varian lembut memakai tinta gelap.
bool shareCardGradientUsesDarkInk(ShareCardGradient gradient) =>
    switch (gradient) {
      ShareCardGradient.mawar ||
      ShareCardGradient.senja ||
      ShareCardGradient.lavender ||
      ShareCardGradient.krem ||
      ShareCardGradient.kapas => false,
      _ => true,
    };
