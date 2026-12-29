class EndHaidPeriodRequestModel {
  final String endedOn;
  final String planChoice;
  final String resumeOn;

  const EndHaidPeriodRequestModel({
    required this.endedOn,
    required this.planChoice,
    required this.resumeOn,
  });

  factory EndHaidPeriodRequestModel.fromDomain({
    required DateTime endedOn,
    required String planChoice,
    String resumeOn = 'tomorrow',
  }) {
    return EndHaidPeriodRequestModel(
      endedOn: _date(endedOn),
      planChoice: planChoice,
      resumeOn: resumeOn,
    );
  }

  Map<String, dynamic> toJson() => {
    'endedOn': endedOn,
    'planChoice': planChoice,
    'resumeOn': resumeOn,
  };

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
