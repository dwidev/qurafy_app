import 'package:flutter/material.dart';

/// Palet khusus lencana trofi. Satu-satunya tempat warna di luar keluarga
/// putih-hitam-hijau, disetujui produk untuk hierarki kelangkaan.
///
/// Alasan: tingkat trofi harus terbaca sebagai jarak pencapaian, dan tiga
/// tingkat hijau tidak cukup berbeda pada lencana 56px. Rampanya sengaja
/// gelap (slate → petrol → wine) supaya angka putih tetap kontras, dengan tepi
/// emas lembut hanya di tingkat tertinggi.
class TrophyPalette {
  TrophyPalette._();

  static const Color commonStart = Color(0xFF55657D);
  static const Color commonEnd = Color(0xFF2B3542);

  static const Color rareStart = Color(0xFF1E4E79);
  static const Color rareEnd = Color(0xFF0A2337);

  static const Color epicStart = Color(0xFF6B1F3A);
  static const Color epicEnd = Color(0xFF2A0A16);

  /// Tepi emas lembut untuk tingkat `epic`.
  static const Color epicRim = Color(0xFFD3B072);

  /// Tingkat mythic: hijau gelap khas Qurafy dengan kilau bintang 8.
  static const Color mythicStart = Color(0xFF064E3B);
  static const Color mythicEnd = Color(0xFF022C22);

  /// Tepi mint-emerald bercahaya lembut untuk tingkat `mythic`.
  static const Color mythicRim = Color(0xFF6EE7B7);

  /// Emas mulia berkilau untuk tingkat mahkota tertinggi (`legendary`).
  static const Color legendaryStart = Color(0xFFFCD34D);
  static const Color legendaryEnd = Color(0xFF92400E);

  /// Emas penuh bercahaya untuk tepi dan kilauan tingkat tertinggi.
  static const Color legendaryRim = Color(0xFFFFFBEB);
}
