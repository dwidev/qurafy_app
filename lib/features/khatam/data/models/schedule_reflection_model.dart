import '../../domain/entities/schedule_reflection.dart';

class ScheduleReflectionModel {
  final String? id;
  final String? scheduleId;
  final String feelingEmoji;
  final String feelingLabel;
  final String? encryptedContent;
  final String? encryptionIv;
  final String? createdAt;

  const ScheduleReflectionModel({
    this.id,
    this.scheduleId,
    required this.feelingEmoji,
    required this.feelingLabel,
    this.encryptedContent,
    this.encryptionIv,
    this.createdAt,
  });

  factory ScheduleReflectionModel.fromJson(Map<String, dynamic> json) {
    return ScheduleReflectionModel(
      id: json['id'] as String?,
      scheduleId: json['scheduleId'] as String?,
      feelingEmoji: json['feelingEmoji'] as String? ?? '🤲',
      feelingLabel: json['feelingLabel'] as String? ?? '',
      encryptedContent: json['encryptedContent'] as String?,
      encryptionIv: json['encryptionIv'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (scheduleId != null) 'scheduleId': scheduleId,
      'feelingEmoji': feelingEmoji,
      'feelingLabel': feelingLabel,
      if (encryptedContent != null) 'encryptedContent': encryptedContent,
      if (encryptionIv != null) 'encryptionIv': encryptionIv,
      if (createdAt != null) 'createdAt': createdAt,
    };
  }

  ScheduleReflection toDomain() {
    return ScheduleReflection(
      id: id,
      scheduleId: scheduleId,
      feelingEmoji: feelingEmoji,
      feelingLabel: feelingLabel,
      encryptedContent: encryptedContent,
      encryptionIv: encryptionIv,
      createdAt: createdAt != null ? DateTime.tryParse(createdAt!) : null,
    );
  }
}
