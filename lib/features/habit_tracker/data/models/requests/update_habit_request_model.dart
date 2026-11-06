import '../../../domain/entities/habit.dart';

/// Body `PATCH /api/v1/habits/:id` (`docs/api-contract.md` §12.3).
///
/// Hanya field yang berubah yang dikirim; `null` berarti tidak diubah.
class UpdateHabitRequestModel {
  final bool? isPinned;
  final HabitStatus? status;

  const UpdateHabitRequestModel({this.isPinned, this.status});

  Map<String, dynamic> toJson() => {
    if (isPinned != null) 'isPinned': isPinned,
    if (status != null) 'status': status!.wireValue,
  };
}
