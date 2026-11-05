import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Pemetaan [iconKey] (string dari domain) ke `IconData` Lucide.
///
/// Domain menyimpan kunci string karena tidak boleh import Flutter
/// (`AGENTS.md` §2.4). Di sini kunci dipetakan ke ikon line Lucide yang
/// konsisten dengan §10 design system: stroke tipis, tanpa fill.
class HabitIcon {
  HabitIcon._();

  static IconData of(String key) => switch (key) {
    'sunrise' => LucideIcons.sunrise,
    'sunset' => LucideIcons.sunset,
    'sun' => LucideIcons.sun,
    'cloudSun' => LucideIcons.cloudSun,
    'moon' => LucideIcons.moon,
    'bookOpen' => LucideIcons.bookOpen,
    'heart' => LucideIcons.heart,
    'star' => LucideIcons.star,
    'handHeart' => LucideIcons.handHeart,
    'activity' => LucideIcons.activity,
    'droplet' => LucideIcons.droplet,
    'bed' => LucideIcons.bed,
    'book' => LucideIcons.book,
    _ => LucideIcons.circle,
  };
}
