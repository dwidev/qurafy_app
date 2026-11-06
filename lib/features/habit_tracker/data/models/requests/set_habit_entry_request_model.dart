/// Body `PUT /api/v1/habits/:id/entries/:date` — nilai absolut, bukan delta.
class SetHabitEntryRequestModel {
  final int value;

  const SetHabitEntryRequestModel({required this.value});

  Map<String, dynamic> toJson() => {'value': value};
}
