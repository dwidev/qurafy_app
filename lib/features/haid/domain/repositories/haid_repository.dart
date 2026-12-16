import '../entities/haid_period.dart';
import '../entities/haid_summary.dart';

/// Kontrak data tracker haid. Implementasi memakai API `GET/POST/PATCH/DELETE
/// /api/v1/me/haid/periods` dan `GET /api/v1/me/haid/summary`.
abstract class HaidRepository {
  Future<List<HaidPeriod>> getPeriods();

  Future<HaidSummary> getSummary();

  Future<HaidPeriod> createPeriod({
    required DateTime startedOn,
    DateTime? endedOn,
    String? note,
  });

  Future<HaidPeriod> updatePeriod(
    String id, {
    DateTime? startedOn,
    DateTime? endedOn,
    String? note,
  });

  Future<void> deletePeriod(String id);
}
