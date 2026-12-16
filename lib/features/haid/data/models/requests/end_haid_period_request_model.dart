class EndHaidPeriodRequestModel {
  final String endedOn;
  final String planChoice;

  const EndHaidPeriodRequestModel({
    required this.endedOn,
    required this.planChoice,
  });

  factory EndHaidPeriodRequestModel.fromDomain({
    required DateTime endedOn,
    required String planChoice,
  }) {
    return EndHaidPeriodRequestModel(
      endedOn: _date(endedOn),
      planChoice: planChoice,
    );
  }

  Map<String, dynamic> toJson() => {
    'endedOn': endedOn,
    'planChoice': planChoice,
  };

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
