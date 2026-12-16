import 'package:equatable/equatable.dart';

/// Status Haid Pause yang diturunkan server pada rencana khatam aktif.
///
/// Ada hanya selama periode haid terbuka. [expectedEndOn] adalah H =
/// started_on + period_length_days - 1.
class KhatamHaidPause extends Equatable {
  final String periodId;
  final DateTime startedOn;
  final DateTime expectedEndOn;

  const KhatamHaidPause({
    required this.periodId,
    required this.startedOn,
    required this.expectedEndOn,
  });

  @override
  List<Object?> get props => [periodId, startedOn, expectedEndOn];
}
