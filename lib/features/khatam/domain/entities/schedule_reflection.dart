import 'package:equatable/equatable.dart';

class ScheduleReflection extends Equatable {
  final String? id;
  final String? scheduleId;
  final String feelingEmoji;
  final String feelingLabel;
  final String? encryptedContent;
  final String? encryptionIv;
  final DateTime? createdAt;

  const ScheduleReflection({
    this.id,
    this.scheduleId,
    required this.feelingEmoji,
    required this.feelingLabel,
    this.encryptedContent,
    this.encryptionIv,
    this.createdAt,
  });

  @override
  List<Object?> get props => [
    id,
    scheduleId,
    feelingEmoji,
    feelingLabel,
    encryptedContent,
    encryptionIv,
    createdAt,
  ];
}
