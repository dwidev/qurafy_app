import '../../../domain/entities/habit.dart';

/// Body `PATCH /api/v1/habits/:id` (`docs/api-contract.md` §12.3).
///
/// Hanya field yang berubah yang dikirim; `null` berarti tidak diubah.
/// `category` dan `mode` sengaja tidak ada karena server menolak perubahannya.
class UpdateHabitRequestModel {
  final String? title;
  final String? iconKey;
  final String? scheduleLabel;
  final int? target;
  final String? targetUnit;
  final bool? isPinned;
  final HabitStatus? status;
  final String? startDate;
  final bool? reminderEnabled;
  final String? reminderTime;

  const UpdateHabitRequestModel({
    this.title,
    this.iconKey,
    this.scheduleLabel,
    this.target,
    this.targetUnit,
    this.isPinned,
    this.status,
    this.startDate,
    this.reminderEnabled,
    this.reminderTime,
  });

  /// Semua field yang boleh diubah dari form edit. Pengingat ikut dikirim
  /// sebagai partial update; `null` berarti tidak diubah.
  factory UpdateHabitRequestModel.fromDomain(Habit habit) {
    final isIncrement = habit.mode == HabitMode.increment;
    final reminder = habit.reminder;
    return UpdateHabitRequestModel(
      title: habit.title,
      iconKey: habit.iconKey,
      scheduleLabel: habit.scheduleLabel,
      target: isIncrement ? habit.target : null,
      targetUnit: isIncrement ? habit.targetUnit : null,
      isPinned: habit.isPinned,
      startDate: habit.startDate,
      reminderEnabled: reminder?.enabled,
      reminderTime: reminder?.time.label,
    );
  }

  Map<String, dynamic> toJson() => {
    if (title != null) 'title': title,
    if (iconKey != null) 'iconKey': iconKey,
    if (scheduleLabel != null) 'scheduleLabel': scheduleLabel,
    if (target != null) 'target': target,
    if (targetUnit != null) 'targetUnit': targetUnit,
    if (isPinned != null) 'isPinned': isPinned,
    if (status != null) 'status': status!.wireValue,
    if (startDate != null) 'startDate': startDate,
    if (reminderEnabled != null) 'reminderEnabled': reminderEnabled,
    if (reminderTime != null) 'reminderTime': reminderTime,
  };
}
