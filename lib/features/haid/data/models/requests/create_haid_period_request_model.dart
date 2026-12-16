class CreateHaidPeriodRequestModel {
  final String startedOn;
  final String? endedOn;
  final String? note;

  const CreateHaidPeriodRequestModel({
    required this.startedOn,
    this.endedOn,
    this.note,
  });

  factory CreateHaidPeriodRequestModel.fromDomain({
    required DateTime startedOn,
    DateTime? endedOn,
    String? note,
  }) {
    return CreateHaidPeriodRequestModel(
      startedOn: _date(startedOn),
      endedOn: endedOn == null ? null : _date(endedOn),
      note: note,
    );
  }

  Map<String, dynamic> toJson() => {
    'startedOn': startedOn,
    'endedOn': ?endedOn,
    'note': ?note,
  };

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
