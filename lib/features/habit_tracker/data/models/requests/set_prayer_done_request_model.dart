/// Body `PUT /api/v1/habits/prayers/:prayerKey/entries/:date`.
class SetPrayerDoneRequestModel {
  final bool done;

  const SetPrayerDoneRequestModel({required this.done});

  Map<String, dynamic> toJson() => {'done': done};
}
