import 'entities/habit.dart';

/// Kategori yang bisa dipilih di form habit.
///
/// Sepuluh pertama tampil langsung; sisanya muncul setelah pil "+kategori"
/// diketuk. Nilai kategori dikirim apa adanya ke backend.
class HabitCategoryOption {
  final HabitCategory category;
  final String iconKey;

  const HabitCategoryOption({required this.category, required this.iconKey});

  String get label => category.label;
}

const habitCategoryCatalog = <HabitCategoryOption>[
  HabitCategoryOption(iconKey: 'heart', category: HabitCategory.worship),
  HabitCategoryOption(iconKey: 'bookOpen', category: HabitCategory.quran),
  HabitCategoryOption(iconKey: 'droplet', category: HabitCategory.selfCare),
  HabitCategoryOption(iconKey: 'book', category: HabitCategory.learning),
  HabitCategoryOption(iconKey: 'dumbbell', category: HabitCategory.exercise),
  HabitCategoryOption(iconKey: 'handHeart', category: HabitCategory.health),
  HabitCategoryOption(iconKey: 'bed', category: HabitCategory.sleep),
  HabitCategoryOption(iconKey: 'users', category: HabitCategory.family),
  HabitCategoryOption(iconKey: 'briefcase', category: HabitCategory.work),
  HabitCategoryOption(iconKey: 'coffee', category: HabitCategory.social),
  HabitCategoryOption(iconKey: 'sunrise', category: HabitCategory.morning),
  HabitCategoryOption(iconKey: 'moon', category: HabitCategory.night),
  HabitCategoryOption(iconKey: 'utensils', category: HabitCategory.food),
  HabitCategoryOption(iconKey: 'wallet', category: HabitCategory.finance),
  HabitCategoryOption(iconKey: 'palette', category: HabitCategory.hobby),
  HabitCategoryOption(iconKey: 'house', category: HabitCategory.household),
  HabitCategoryOption(iconKey: 'brush', category: HabitCategory.creativity),
  HabitCategoryOption(iconKey: 'penLine', category: HabitCategory.writing),
  HabitCategoryOption(iconKey: 'music', category: HabitCategory.music),
  HabitCategoryOption(iconKey: 'showerHead', category: HabitCategory.hygiene),
  HabitCategoryOption(iconKey: 'sparkles', category: HabitCategory.reflection),
  HabitCategoryOption(iconKey: 'target', category: HabitCategory.productivity),
  HabitCategoryOption(iconKey: 'chefHat', category: HabitCategory.cooking),
  HabitCategoryOption(iconKey: 'languages', category: HabitCategory.language),
  // "Lainnya" sengaja paling akhir: baru muncul setelah "+kategori" diketuk.
  HabitCategoryOption(iconKey: 'star', category: HabitCategory.other),
];
