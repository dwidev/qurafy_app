import '../../../../../core/utils/request_id.dart';
import '../../../domain/entities/habit.dart';

/// Body `POST /api/v1/habits` (`docs/api-contract.md` §12.2).
class CreateHabitRequestModel {
  final String requestId;
  final String title;
  final String iconKey;
  final String category;
  final String mode;
  final String scheduleLabel;
  final int? target;
  final String targetUnit;
  final bool isPinned;
  final String source;
  final String? startDate;
  final bool? reminderEnabled;
  final String? reminderTime;

  const CreateHabitRequestModel({
    required this.requestId,
    required this.title,
    required this.iconKey,
    required this.category,
    required this.mode,
    required this.scheduleLabel,
    required this.target,
    required this.targetUnit,
    required this.isPinned,
    required this.source,
    this.startDate,
    this.reminderEnabled,
    this.reminderTime,
  });

  factory CreateHabitRequestModel.fromDomain(Habit habit) {
    final isIncrement = habit.mode == HabitMode.increment;
    final reminder = habit.reminder;
    return CreateHabitRequestModel(
      requestId: generateRequestId(),
      title: habit.title,
      iconKey: _wireIconKey(habit.iconKey),
      category: habit.category.name,
      mode: isIncrement ? 'increment' : 'done',
      scheduleLabel: habit.scheduleLabel,
      target: isIncrement ? habit.target : null,
      targetUnit: isIncrement ? habit.targetUnit : '',
      isPinned: habit.isPinned,
      source: 'manual',
      startDate: habit.startDate,
      reminderEnabled: reminder?.enabled,
      reminderTime: reminder?.time.label,
    );
  }

  /// Backend hanya menerima 13 `iconKey` (§12.2). Ikon kategori tampilan yang
  /// lebih rinci dipetakan ke ikon terdekat dari allowlist itu.
  static String _wireIconKey(String key) => switch (key) {
    'dumbbell' || 'target' => 'activity',
    'users' || 'coffee' => 'handHeart',
    'briefcase' || 'wallet' || 'penLine' || 'languages' => 'book',
    'utensils' || 'chefHat' || 'showerHead' => 'droplet',
    'sunrise' ||
    'sun' ||
    'cloudSun' ||
    'sunset' ||
    'moon' ||
    'star' ||
    'bookOpen' ||
    'book' ||
    'heart' ||
    'handHeart' ||
    'activity' ||
    'droplet' ||
    'bed' => key,
    _ => 'star',
  };

  Map<String, dynamic> toJson() => {
    'requestId': requestId,
    'title': title,
    'iconKey': iconKey,
    'category': category,
    'mode': mode,
    'scheduleLabel': scheduleLabel,
    'target': target,
    'targetUnit': targetUnit,
    'isPinned': isPinned,
    'source': source,
    if (startDate != null) 'startDate': startDate,
    if (reminderEnabled != null) 'reminderEnabled': reminderEnabled,
    if (reminderTime != null) 'reminderTime': reminderTime,
  };
}
