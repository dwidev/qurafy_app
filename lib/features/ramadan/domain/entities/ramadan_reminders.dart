import 'package:equatable/equatable.dart';

/// Preferensi pengingat khusus ibadah Ramadan (simulasi lokal UI-only).
class RamadanReminders extends Equatable {
  final bool tilawahEnabled;
  final bool imsakIftarEnabled;
  final bool tarawihEnabled;

  const RamadanReminders({
    required this.tilawahEnabled,
    required this.imsakIftarEnabled,
    required this.tarawihEnabled,
  });

  /// Membuat salinan preferensi pengingat dengan nilai yang diperbarui.
  RamadanReminders copyWith({
    bool? tilawahEnabled,
    bool? imsakIftarEnabled,
    bool? tarawihEnabled,
  }) {
    return RamadanReminders(
      tilawahEnabled: tilawahEnabled ?? this.tilawahEnabled,
      imsakIftarEnabled: imsakIftarEnabled ?? this.imsakIftarEnabled,
      tarawihEnabled: tarawihEnabled ?? this.tarawihEnabled,
    );
  }

  @override
  List<Object?> get props => [
    tilawahEnabled,
    imsakIftarEnabled,
    tarawihEnabled,
  ];
}
