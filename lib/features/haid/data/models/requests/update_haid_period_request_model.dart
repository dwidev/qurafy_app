class UpdateHaidPeriodRequestModel {
  final String? startedOn;
  final String? endedOn;
  final String? note;

  const UpdateHaidPeriodRequestModel({this.startedOn, this.endedOn, this.note});

  factory UpdateHaidPeriodRequestModel.fromDomain({
    DateTime? startedOn,
    DateTime? endedOn,
    String? note,
  }) {
    return UpdateHaidPeriodRequestModel(
      startedOn: startedOn == null ? null : _date(startedOn),
      endedOn: endedOn == null ? null : _date(endedOn),
      note: note,
    );
  }

  Map<String, dynamic> toJson() => {
    'startedOn': ?startedOn,
    'endedOn': ?endedOn,
    'note': ?note,
  };

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
