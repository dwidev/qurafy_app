// physical_timer_params.dart

class PhysicalTimerParams {
  final bool isFocus;
  final String scheduleId;
  final int startSurah;
  final int startVerse;
  final int endSurah;
  final int endVerse;
  final int endPage;
  final int dayNumber;
  final int totalDays;
  final String planTitle;
  final String targetTitle;

  const PhysicalTimerParams({
    required this.isFocus,
    required this.scheduleId,
    required this.startSurah,
    required this.startVerse,
    required this.endSurah,
    required this.endVerse,
    required this.endPage,
    required this.dayNumber,
    required this.totalDays,
    required this.planTitle,
    required this.targetTitle,
  });

  /// Parse dari query parameters GoRouter.
  /// Return null kalau ada data wajib yang hilang / tidak valid.
  static PhysicalTimerParams? tryParse(Map<String, String> params) {
    final scheduleId = params['scheduleId'];
    final startSurah = int.tryParse(params['startSurah'] ?? '');
    final startVerse = int.tryParse(params['startVerse'] ?? '');
    final endSurah = int.tryParse(params['endSurah'] ?? '');
    final endVerse = int.tryParse(params['endVerse'] ?? '');
    final endPage = int.tryParse(params['endPage'] ?? '');
    final dayNumber = int.tryParse(params['dayNumber'] ?? '');
    final totalDays = int.tryParse(params['totalDays'] ?? '');
    final planTitle = params['planTitle'];
    final targetTitle = params['targetTitle'];

    if (scheduleId == null || scheduleId.trim().isEmpty) return null;
    if (startSurah == null || startSurah < 1 || startSurah > 114) return null;
    if (endSurah == null || endSurah < 1 || endSurah > 114) return null;
    if (startVerse == null || startVerse < 1) return null;
    if (endVerse == null || endVerse < 1) return null;
    if (endPage == null || endPage < 1) return null;
    if (dayNumber == null || dayNumber < 1) return null;
    if (totalDays == null || totalDays < 1) return null;
    if (dayNumber > totalDays) return null;
    if (planTitle == null || planTitle.trim().isEmpty) return null;
    if (targetTitle == null || targetTitle.trim().isEmpty) return null;

    final validOrder =
        endSurah > startSurah ||
        (endSurah == startSurah && endVerse >= startVerse);
    if (!validOrder) return null;

    return PhysicalTimerParams(
      isFocus: params['focus'] == 'true',
      scheduleId: scheduleId,
      startSurah: startSurah,
      startVerse: startVerse,
      endSurah: endSurah,
      endVerse: endVerse,
      endPage: endPage,
      dayNumber: dayNumber,
      totalDays: totalDays,
      planTitle: planTitle,
      targetTitle: targetTitle,
    );
  }
}
