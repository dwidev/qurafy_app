class RegeneratePlanRequestModel {
  final String targetDate;
  final String operation;

  const RegeneratePlanRequestModel({
    required this.targetDate,
    required this.operation,
  });

  Map<String, dynamic> toJson() {
    return {'targetDate': targetDate, 'operation': operation};
  }
}
