class EndHaidPeriodRequestModel {
  final String endedOn;
  final String planAdjustment;

  const EndHaidPeriodRequestModel({
    required this.endedOn,
    required this.planAdjustment,
  });

  factory EndHaidPeriodRequestModel.fromDomain({
    required DateTime endedOn,
    required String planAdjustment,
  }) {
    return EndHaidPeriodRequestModel(
      endedOn: _date(endedOn),
      planAdjustment: planAdjustment,
    );
  }

  Map<String, dynamic> toJson() => {
    'endedOn': endedOn,
    'planAdjustment': planAdjustment,
  };

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
