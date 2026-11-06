import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Pemetaan `iconKey` (string dari domain/API) ke `IconData` Lucide.
///
/// Tinggal di `core/` karena dipakai dua fitur — Habit Tracker dan kartu habit
/// di Home (`AGENTS.md` §2.3). Domain tetap menyimpan kunci string karena tidak
/// boleh import Flutter (`AGENTS.md` §2.4).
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
    'dumbbell' => LucideIcons.dumbbell,
    'users' => LucideIcons.users,
    'briefcase' => LucideIcons.briefcase,
    'coffee' => LucideIcons.coffee,
    'utensils' => LucideIcons.utensils,
    'wallet' => LucideIcons.wallet,
    'palette' => LucideIcons.palette,
    'house' => LucideIcons.house,
    'brush' => LucideIcons.brush,
    'penLine' => LucideIcons.penLine,
    'music' => LucideIcons.music,
    'showerHead' => LucideIcons.showerHead,
    'sparkles' => LucideIcons.sparkles,
    'target' => LucideIcons.target,
    'chefHat' => LucideIcons.chefHat,
    'languages' => LucideIcons.languages,
    _ => LucideIcons.circle,
  };
}
