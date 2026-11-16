import '../entities/milestone_progress.dart';

abstract class MilestoneRepository {
  Future<MilestoneProgress> getMilestones();
}
