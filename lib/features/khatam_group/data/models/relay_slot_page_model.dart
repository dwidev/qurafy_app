import '../../domain/repositories/khatam_group_repository.dart';
import 'relay_slot_model.dart';

/// DTO halaman papan giliran (`docs/api-contract.md` §3.20.4).
///
/// Envelope paginasi: `data` = array relay slot, plus `pagination` sibling.
class RelaySlotPageModel extends RelaySlotPage {
  const RelaySlotPageModel({
    required super.slots,
    required super.page,
    required super.limit,
    required super.totalItems,
    required super.totalPages,
    required super.hasNextPage,
    super.summary,
  });

  /// Diparsing dari envelope lengkap (`data` + `pagination` + `summary`).
  factory RelaySlotPageModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] as List<dynamic>? ?? const [];
    final slots = rawData
        .whereType<Map<String, dynamic>>()
        .map(RelaySlotModel.fromJson)
        .toList();

    final pagination = json['pagination'] as Map<String, dynamic>? ?? const {};
    final summary = json['summary'] as Map<String, dynamic>?;

    return RelaySlotPageModel(
      slots: slots,
      page: pagination['page'] as int? ?? 1,
      limit: pagination['limit'] as int? ?? 20,
      totalItems: pagination['totalItems'] as int? ?? slots.length,
      totalPages: pagination['totalPages'] as int? ?? 1,
      hasNextPage: pagination['hasNextPage'] as bool? ?? false,
      summary: summary == null
          ? null
          : RelaySlotSummary(
              totalSlots: summary['totalSlots'] as int? ?? 0,
              doneSlots: summary['doneSlots'] as int? ?? 0,
              openSlots: summary['openSlots'] as int? ?? 0,
            ),
    );
  }
}
