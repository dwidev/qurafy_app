import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/domain/habit_category_catalog.dart';

void main() {
  test(
    'katalog kategori punya 10+ pilihan dan semua dipetakan ke kategori server',
    () {
      expect(habitCategoryCatalog.length, greaterThan(10));

      final categories = <HabitCategory>{};
      for (final option in habitCategoryCatalog) {
        expect(option.label, isNotEmpty);
        expect(option.iconKey, isNotEmpty);
        expect(
          categories.add(option.category),
          isTrue,
          reason: 'kategori duplikat: ${option.category}',
        );
        expect(
          option.category,
          isNot(HabitCategory.prayer),
          reason: 'server menolak category prayer (§12.2)',
        );
      }
    },
  );

  test('setiap kategori punya teks pengingat sendiri yang cukup pendek', () {
    final bodies = <String>{};
    for (final category in HabitCategory.values) {
      final body = category.reminderBody;
      expect(body, isNotEmpty, reason: '${category.name} kosong');
      expect(
        body.length,
        lessThanOrEqualTo(60),
        reason: '${category.name}: $body',
      );
      expect(bodies.add(body), isTrue, reason: 'teks duplikat: $body');
    }
  });
}
