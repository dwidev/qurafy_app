class KhatamPlan {
  final String id;
  final String title;
  final int targetDays;
  final int currentDay;
  final int totalPages;
  final int readPages;

  const KhatamPlan({
    required this.id,
    required this.title,
    required this.targetDays,
    required this.currentDay,
    required this.totalPages,
    required this.readPages,
  });
}
