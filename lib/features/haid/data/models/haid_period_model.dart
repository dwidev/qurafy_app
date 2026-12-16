import '../../domain/entities/haid_period.dart';

class HaidPeriodModel extends HaidPeriod {
  const HaidPeriodModel({
    required super.id,
    required super.startedOn,
    super.endedOn,
    super.note,
    super.expectedEndOn,
  });

  factory HaidPeriodModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('ID periode haid tidak valid.');
    }
    return HaidPeriodModel(
      id: id,
      startedOn: _parseRequiredDate(json['startedOn']),
      endedOn: _parseDate(json['endedOn']),
      note: json['note'] as String?,
      expectedEndOn: _parseDate(json['expectedEndOn']),
    );
  }

  static DateTime _parseRequiredDate(Object? value) {
    final parsed = _parseDate(value);
    if (parsed == null) {
      throw const FormatException('Tanggal periode haid tidak valid.');
    }
    return parsed;
  }

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
}
