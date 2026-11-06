import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/habit_tracker/data/models/requests/create_habit_request_model.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/domain/habit_category_catalog.dart';

const _serverIconKeys = {
  'sunrise',
  'sun',
  'cloudSun',
  'sunset',
  'moon',
  'star',
  'bookOpen',
  'book',
  'heart',
  'handHeart',
  'activity',
  'droplet',
  'bed',
};

void main() {
  test('kategori server dikirim apa adanya sesuai §12.2', () {
    const habit = Habit(
      id: 'h-1',
      title: 'Lari pagi',
      iconKey: 'activity',
      category: HabitCategory.exercise,
    );

    final json = CreateHabitRequestModel.fromDomain(habit).toJson();

    expect(json['category'], 'exercise');
  });

  test('kategori katalog dikirim dengan wire value yang benar', () {
    for (final option in habitCategoryCatalog) {
      final habit = Habit(
        id: option.category.name,
        title: option.label,
        iconKey: option.iconKey,
        category: option.category,
      );
      final json = CreateHabitRequestModel.fromDomain(habit).toJson();

      expect(json['category'], option.category.name);
      expect(
        _serverIconKeys,
        contains(json['iconKey']),
        reason: 'ikon ${option.iconKey}',
      );
    }
  });

  test('katalog memuat seluruh kategori non-sholat', () {
    final listed = habitCategoryCatalog.map((o) => o.category).toSet();

    expect(listed, HabitCategory.values.toSet()..remove(HabitCategory.prayer));
  });
}
