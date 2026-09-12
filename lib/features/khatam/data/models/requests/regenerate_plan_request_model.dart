class RegeneratePlanRequestModel {
  final String targetDate;

  const RegeneratePlanRequestModel({required this.targetDate});

  Map<String, dynamic> toJson() {
    return {'targetDate': targetDate};
  }
}
