import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_kind_state.dart';

class ReminderKindStateModel extends ReminderKindState {
  const ReminderKindStateModel({
    required super.kind,
    super.isActive,
    super.requiresPro,
    super.availableInTier,
    super.nextSendAt,
  });

  /// Mengembalikan null untuk jenis yang tidak dikenal, supaya jenis baru dari
  /// server tidak membuat seluruh layar gagal dibaca.
  static ReminderKindStateModel? tryFromJson(Map<String, dynamic> json) {
    final kind = ReminderKind.tryParse(json['kind'] as String?);
    if (kind == null) return null;

    final rawNextSendAt = json['nextSendAt'] as String?;

    return ReminderKindStateModel(
      kind: kind,
      isActive: json['isActive'] as bool? ?? false,
      requiresPro: json['requiresPro'] as bool? ?? false,
      availableInTier: json['availableInTier'] as bool? ?? true,
      nextSendAt: rawNextSendAt == null
          ? null
          : DateTime.tryParse(rawNextSendAt),
    );
  }
}
