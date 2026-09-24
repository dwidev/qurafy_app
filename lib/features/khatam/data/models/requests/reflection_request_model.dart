import '../../../domain/entities/schedule_reflection.dart';

class ReflectionRequestModel {
  final String feelingEmoji;
  final String feelingLabel;
  final String? encryptedContent;
  final String? encryptionIv;

  const ReflectionRequestModel({
    required this.feelingEmoji,
    required this.feelingLabel,
    this.encryptedContent,
    this.encryptionIv,
  });

  factory ReflectionRequestModel.fromDomain(ScheduleReflection domain) {
    return ReflectionRequestModel(
      feelingEmoji: domain.feelingEmoji,
      feelingLabel: domain.feelingLabel,
      encryptedContent: domain.encryptedContent,
      encryptionIv: domain.encryptionIv,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'feelingEmoji': feelingEmoji,
      'feelingLabel': feelingLabel,
      if (encryptedContent != null) 'encryptedContent': encryptedContent,
      if (encryptionIv != null) 'encryptionIv': encryptionIv,
    };
  }
}
