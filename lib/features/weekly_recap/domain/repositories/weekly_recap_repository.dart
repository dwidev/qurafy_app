import '../entities/weekly_recap.dart';

abstract class WeeklyRecapRepository {
  Future<WeeklyRecap> getWeeklyRecap({required String weekStart});
  Future<bool> isDismissed(String weekStart);
  Future<void> markDismissed(String weekStart);
}
